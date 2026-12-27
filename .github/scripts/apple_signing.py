#!/usr/bin/env python3
"""Prepara certificado Apple Distribution y perfil App Store para TestFlight.

Solo biblioteca estándar, openssl y security. No imprime la clave, el JWT
ni el contenido del perfil. El certificado recién creado no se borra al
terminar: App Store Connect lo necesita mientras procesa el build.
"""

from __future__ import annotations

import base64
import json
import os
import plistlib
import shlex
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from datetime import datetime, timedelta, timezone
from pathlib import Path

API = "https://api.appstoreconnect.apple.com/v1"
WWDR = "https://www.apple.com/certificateauthority/AppleWWDRCAG3.cer"


def morir(mensaje: str) -> None:
    print(mensaje, file=sys.stderr, flush=True)
    raise SystemExit(1)


def openssl_p12() -> list[str]:
    """El openssl del PATH en el runner es OpenSSL 3 y escribe un .p12 que
    `security import` no abre. El de /usr/bin es el LibreSSL de macOS."""
    if Path("/usr/bin/openssl").exists():
        return ["/usr/bin/openssl"]
    return ["openssl"]


def correr(orden: list[str], entrada: bytes | None = None) -> bytes:
    hecho = subprocess.run(orden, input=entrada, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if hecho.returncode != 0:
        # El stderr de openssl puede citar rutas, no el contenido de la clave.
        detalle = hecho.stderr.decode("utf-8", "replace").strip().splitlines()
        morir(f"Falló {' '.join(orden[:3])}: {detalle[-1] if detalle else hecho.returncode}")
    return hecho.stdout


def b64url(datos: bytes) -> str:
    return base64.urlsafe_b64encode(datos).rstrip(b"=").decode("ascii")


def der_a_raw(firma: bytes) -> bytes:
    """Pasa la firma ECDSA de DER a R||S de 64 bytes, que es lo que pide JWT."""
    if len(firma) < 8 or firma[0] != 0x30:
        morir("La firma de openssl no vino en DER")
    indice = 2 if firma[1] < 0x80 else 3

    def leer_entero(pos: int) -> tuple[bytes, int]:
        if firma[pos] != 0x02:
            morir("La firma DER no trae enteros")
        largo = firma[pos + 1]
        inicio = pos + 2
        valor = firma[inicio : inicio + largo].lstrip(b"\x00")
        return valor.rjust(32, b"\x00"), inicio + largo

    r, indice = leer_entero(indice)
    s, _ = leer_entero(indice)
    if len(r) != 32 or len(s) != 32:
        morir("La firma ES256 no mide 64 bytes")
    return r + s


def jwt() -> str:
    clave = os.environ["KEY_PATH"]
    cabecera = b64url(json.dumps({"alg": "ES256", "kid": os.environ["APP_STORE_CONNECT_KEY_ID"], "typ": "JWT"}, separators=(",", ":")).encode())
    ahora = int(time.time())
    carga = b64url(
        json.dumps(
            {"iss": os.environ["APP_STORE_CONNECT_ISSUER_ID"], "iat": ahora, "exp": ahora + 1100, "aud": "appstoreconnect-v1"},
            separators=(",", ":"),
        ).encode()
    )
    mensaje = f"{cabecera}.{carga}".encode()
    der = correr(["openssl", "dgst", "-sha256", "-sign", clave], mensaje)
    return f"{cabecera}.{carga}.{b64url(der_a_raw(der))}"


def pedir(metodo: str, ruta: str, cuerpo: dict | None = None) -> dict:
    datos = None if cuerpo is None else json.dumps(cuerpo).encode()
    peticion = urllib.request.Request(
        API + ruta,
        data=datos,
        method=metodo,
        headers={
            "Authorization": "Bearer " + jwt(),
            "Content-Type": "application/json",
        },
    )
    try:
        with urllib.request.urlopen(peticion, timeout=60) as respuesta:
            crudo = respuesta.read()
    except urllib.error.HTTPError as error:
        detalle = error.read().decode("utf-8", "replace")
        # El cuerpo de error de Apple no incluye la clave ni el JWT.
        morir(f"App Store Connect respondió {error.code} en {metodo} {ruta}: {detalle[:500]}")
    if not crudo:
        return {}
    return json.loads(crudo)


def listar(ruta: str) -> list[dict]:
    salida: list[dict] = []
    siguiente = ruta
    while siguiente:
        pagina = pedir("GET", siguiente)
        salida.extend(pagina.get("data") or [])
        enlace = (pagina.get("links") or {}).get("next")
        if not enlace:
            break
        siguiente = enlace.split("/v1", 1)[1]
    return salida



PREFIJO_MARCA = "TotalPlayer CI cert "

# Certificados que creó este flujo antes de que existiera la marca en el
# perfil. Su clave privada se perdió con el runner, así que no sirven.
# Apple reescribe el sujeto con el nombre del equipo y no guarda el
# CN=TotalPlayer CI del CSR (testflight-ios-10 lo comprobó), así que la
# única huella que queda es la fecha de inicio del propio certificado.
CERTIFICADOS_CONOCIDOS = (
    datetime(2026, 12, 26, 22, 56, 15, tzinfo=timezone.utc),  # testflight-ios-4
    datetime(2026, 12, 27, 14, 1, 5, tzinfo=timezone.utc),  # testflight-ios-8, intento 2
)
# Apple puede redondear la fecha al minuto; diez minutos cubren eso sin
# alcanzar ningún otro certificado, porque la cuenta se activó el 26 dic.
MARGEN_FECHA = timedelta(minutes=10)


def inicio_certificado(certificado: dict) -> datetime | None:
    """notBefore del X.509, en UTC."""
    contenido = (certificado.get("attributes") or {}).get("certificateContent") or ""
    if not contenido:
        return None
    try:
        der = base64.b64decode(contenido)
    except ValueError:
        return None
    orden = openssl_p12() + ["x509", "-noout", "-startdate"]
    if not der.lstrip().startswith(b"-----BEGIN"):
        orden += ["-inform", "DER"]
    # Con LC_ALL=C el mes sale en inglés aunque el runner esté en otro idioma.
    hecho = subprocess.run(
        orden, input=der, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env={**os.environ, "LC_ALL": "C"}
    )
    if hecho.returncode != 0:
        return None
    texto = hecho.stdout.decode("utf-8", "replace").strip()
    if "=" in texto:
        texto = texto.split("=", 1)[1]
    partes = texto.replace("GMT", "").split()
    try:
        return datetime.strptime(" ".join(partes), "%b %d %H:%M:%S %Y").replace(tzinfo=timezone.utc)
    except ValueError:
        return None


def borrar_si_existe(ruta: str) -> None:
    """Borra un perfil de marca. Si Apple ya lo quitó al revocar el certificado, no pasa nada."""
    peticion = urllib.request.Request(API + ruta, method="DELETE", headers={"Authorization": "Bearer " + jwt()})
    try:
        with urllib.request.urlopen(peticion, timeout=60):
            pass
    except urllib.error.HTTPError as error:
        if error.code != 404:
            print(f"Aviso: no se pudo borrar {ruta} ({error.code}).", flush=True)


def marcas_de_perfiles() -> dict[str, list[str]]:
    """IDs de certificado que este flujo dejó escritos en nombres de perfil."""
    marcas: dict[str, list[str]] = {}
    for perfil in listar("/profiles?limit=200"):
        nombre = (perfil.get("attributes") or {}).get("name") or ""
        if nombre.startswith(PREFIJO_MARCA):
            cert_id = nombre[len(PREFIJO_MARCA):].strip()
            if cert_id:
                marcas.setdefault(cert_id, []).append(perfil["id"])
    return marcas


def motivo_propio(certificado: dict, marcas: dict[str, list[str]]) -> str:
    if certificado.get("id") in marcas:
        return "marcado en un perfil TotalPlayer CI"
    inicio = inicio_certificado(certificado)
    if inicio is not None:
        for conocido in CERTIFICADOS_CONOCIDOS:
            if abs(inicio - conocido) <= MARGEN_FECHA:
                return f"fecha de inicio {inicio:%Y-%m-%dT%H:%M:%SZ}, de una ejecución anterior de este flujo"
    return ""


def marcar_certificado(cert_id: str) -> None:
    """Deja el ID del certificado en un perfil para reconocerlo la próxima vez.

    Se crea justo después del certificado, antes de importar la identidad:
    si la importación falla, el certificado ya queda marcado y la siguiente
    ejecución puede revocarlo para hacer sitio. El perfil de firma real se
    sigue creando después, con su nombre de siempre.
    """
    nombre = PREFIJO_MARCA + cert_id
    elegido = None
    for bundle in ("app.totalplayer.ios", "app.totalplayer.tvos"):
        filtro = urllib.parse.quote(bundle, safe="")
        bundles = listar(f"/bundleIds?filter[identifier]={filtro}&limit=10")
        elegido = next((b for b in bundles if (b.get("attributes") or {}).get("identifier") == bundle), None)
        if elegido:
            tipo = "TVOS_APP_STORE" if bundle.endswith("tvos") else "IOS_APP_STORE"
            break
    if not elegido:
        print(f"No se pudo marcar el certificado {cert_id}: no hay Bundle ID de TotalPlayer.", flush=True)
        return
    try:
        pedir(
            "POST",
            "/profiles",
            {
                "data": {
                    "type": "profiles",
                    "attributes": {"name": nombre, "profileType": tipo},
                    "relationships": {
                        "bundleId": {"data": {"type": "bundleIds", "id": elegido["id"]}},
                        "certificates": {"data": [{"type": "certificates", "id": cert_id}]},
                    },
                }
            },
        )
    except SystemExit:
        # Sin marca, el certificado nuevo solo se reconocería si se apunta su
        # fecha a mano. Se avisa y se sigue: la firma de esta ejecución no depende de él.
        print(f"Aviso: no se pudo crear el perfil de marca {nombre}.", flush=True)
        return
    print(f"Certificado {cert_id} marcado en el perfil «{nombre}».", flush=True)


def certificado_a_pem(origen: Path, destino: Path) -> None:
    """App Store Connect devuelve certificateContent en DER.

    El LibreSSL de /usr/bin/openssl solo acepta PEM en `pkcs12 -export` y,
    si recibe DER, sale con «unable to load certificates». OpenSSL 3 sí
    acepta DER, pero no se usa aquí porque su PKCS#12 no lo abre el llavero.
    """
    datos = origen.read_bytes()
    if datos.lstrip().startswith(b"-----BEGIN"):
        destino.write_bytes(datos)
        return
    pem = correr(openssl_p12() + ["x509", "-inform", "DER", "-in", str(origen), "-outform", "PEM"])
    destino.write_bytes(pem)


def preparar_certificado(temporal: Path) -> str:
    marcador = temporal / "certificado-ci.json"
    if marcador.exists():
        return json.loads(marcador.read_text())["id"]

    certificados = listar("/certificates?filter[certificateType]=DISTRIBUTION&limit=200")
    # El tope de Apple se alcanza con 2 certificados de distribución en esta
    # cuenta (409 en testflight-ios-9 y 10). Si ya hay 2, hay que hacer sitio.
    # Solo se revocan los de este flujo: los dos conocidos por su fecha de
    # inicio y los posteriores marcados en un perfil. Uno creado a mano por
    # José Carlos no se toca.
    if len(certificados) >= 2:
        marcas = marcas_de_perfiles()
        propios = []
        for certificado in certificados:
            inicio = inicio_certificado(certificado)
            fecha = f"{inicio:%Y-%m-%dT%H:%M:%SZ}" if inicio else "desconocida"
            motivo = motivo_propio(certificado, marcas)
            print(
                f"Certificado {certificado['id']}: inicio {fecha}; "
                + (f"de este flujo ({motivo})." if motivo else "no es de este flujo."),
                flush=True,
            )
            if motivo:
                propios.append((inicio or datetime.max.replace(tzinfo=timezone.utc), certificado))
        if propios:
            propios.sort(key=lambda par: par[0])
            viejo = propios[0][1]
            print(
                f"Hay {len(certificados)} certificados de distribución. "
                f"Se revoca el más antiguo creado por este flujo: {viejo['id']}.",
                flush=True,
            )
            # Primero la marca: si el perfil sigue enlazado, Apple puede
            # negarse a revocar el certificado.
            for perfil_id in marcas.get(viejo["id"], []):
                borrar_si_existe(f"/profiles/{perfil_id}")
            pedir("DELETE", f"/certificates/{viejo['id']}")
        else:
            print(
                f"Hay {len(certificados)} certificados de distribución y ninguno es de este flujo. "
                "No se revoca ninguno ajeno.",
                flush=True,
            )

    clave = temporal / "distribucion.key"
    csr = temporal / "distribucion.csr"
    correr(["openssl", "genrsa", "-out", str(clave), "2048"])
    os.chmod(clave, 0o600)
    correr(["openssl", "req", "-new", "-key", str(clave), "-out", str(csr), "-subj", "/CN=TotalPlayer CI/O=TotalPlayer"])
    der = correr(["openssl", "req", "-in", str(csr), "-outform", "DER"])
    creado = pedir(
        "POST",
        "/certificates",
        {
            "data": {
                "type": "certificates",
                "attributes": {
                    "certificateType": "DISTRIBUTION",
                    "csrContent": base64.b64encode(der).decode("ascii"),
                },
            }
        },
    )
    cert_id = creado["data"]["id"]
    contenido = creado["data"]["attributes"]["certificateContent"]
    cer = temporal / "distribucion.cer"
    cer.write_bytes(base64.b64decode(contenido))
    marcador.write_text(json.dumps({"id": cert_id}))
    print("Certificado de distribución creado.", flush=True)
    marcar_certificado(cert_id)
    return cert_id


def importar_identidad(temporal: Path) -> str:
    keychain = temporal / "build.keychain-db"
    clave_llavero = os.environ.get("KEYCHAIN_PASS") or base64.b64encode(os.urandom(18)).decode()
    p12 = temporal / "distribucion.p12"
    clave = temporal / "distribucion.key"
    cer = temporal / "distribucion.cer"
    wwdr = temporal / "AppleWWDRCAG3.cer"
    if not wwdr.exists():
        with urllib.request.urlopen(WWDR, timeout=60) as respuesta:
            wwdr.write_bytes(respuesta.read())

    cer_pem = temporal / "distribucion.pem"
    certificado_a_pem(cer, cer_pem)

    orden_p12 = openssl_p12() + [
        "pkcs12", "-export",
        "-inkey", str(clave),
        "-in", str(cer_pem),
        "-out", str(p12),
        "-passout", "pass:totalplayer-ci",
    ]
    if orden_p12[0] != "/usr/bin/openssl":
        # OpenSSL 3, si no queda otro, tiene que escribir el PKCS#12 clásico.
        orden_p12 += ["-legacy", "-keypbe", "PBE-SHA1-3DES", "-certpbe", "PBE-SHA1-3DES", "-macalg", "sha1"]
    correr(orden_p12)
    os.chmod(p12, 0o600)

    if keychain.exists():
        subprocess.run(["security", "delete-keychain", str(keychain)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    correr(["security", "create-keychain", "-p", clave_llavero, str(keychain)])
    correr(["security", "unlock-keychain", "-p", clave_llavero, str(keychain)])
    correr(["security", "set-keychain-settings", "-lut", "21600", str(keychain)])
    correr(["security", "list-keychains", "-d", "user", "-s", str(keychain), "login.keychain-db"])
    correr(["security", "default-keychain", "-s", str(keychain)])
    correr(["security", "import", str(wwdr), "-k", str(keychain), "-T", "/usr/bin/codesign", "-T", "/usr/bin/security"])
    correr([
        "security", "import", str(p12),
        "-k", str(keychain),
        "-P", "totalplayer-ci",
        "-T", "/usr/bin/codesign",
        "-T", "/usr/bin/security",
    ])
    correr([
        "security", "set-key-partition-list",
        "-S", "apple-tool:,apple:,codesign:",
        "-s", "-k", clave_llavero, str(keychain),
    ])

    identidades = correr(["security", "find-identity", "-v", "-p", "codesigning", str(keychain)]).decode()
    sha1 = ""
    for linea in identidades.splitlines():
        partes = linea.strip().split()
        if len(partes) >= 2 and len(partes[1]) == 40 and all(c in "0123456789ABCDEFabcdef" for c in partes[1]):
            sha1 = partes[1].upper()
            break
    if not sha1:
        morir("El llavero temporal no tiene una identidad de firma")
    print(f"Identidad de firma: {sha1}", flush=True)
    # La contraseña del llavero hace falta para borrarlo luego; no se imprime.
    (temporal / "keychain.pass").write_text(clave_llavero)
    os.chmod(temporal / "keychain.pass", 0o600)
    return sha1


def preparar_perfil(plataforma: str, cert_id: str, temporal: Path) -> tuple[str, str, str]:
    if plataforma == "tvos":
        bundle = "app.totalplayer.tvos"
        nombre = "TotalPlayer CI tvOS AppStore"
        tipo = "TVOS_APP_STORE"
    else:
        bundle = "app.totalplayer.ios"
        nombre = "TotalPlayer CI iOS AppStore"
        tipo = "IOS_APP_STORE"

    filtro = urllib.parse.quote(bundle, safe="")
    bundles = listar(f"/bundleIds?filter[identifier]={filtro}&limit=10")
    elegido = next((b for b in bundles if (b.get("attributes") or {}).get("identifier") == bundle), None)
    if not elegido:
        morir(f"No existe el Bundle ID {bundle} en App Store Connect")

    for perfil in listar("/profiles?limit=200"):
        if (perfil.get("attributes") or {}).get("name") == nombre:
            print(f"Se borra el perfil anterior {nombre} para regenerarlo con el certificado actual.", flush=True)
            pedir("DELETE", f"/profiles/{perfil['id']}")

    creado = pedir(
        "POST",
        "/profiles",
        {
            "data": {
                "type": "profiles",
                "attributes": {"name": nombre, "profileType": tipo},
                "relationships": {
                    "bundleId": {"data": {"type": "bundleIds", "id": elegido["id"]}},
                    "certificates": {"data": [{"type": "certificates", "id": cert_id}]},
                },
            }
        },
    )
    contenido = base64.b64decode(creado["data"]["attributes"]["profileContent"])
    bruto = temporal / f"{plataforma}.mobileprovision"
    bruto.write_bytes(contenido)
    plist_xml = correr(["security", "cms", "-D", "-i", str(bruto)])
    perfil = plistlib.loads(plist_xml)
    uuid = perfil.get("UUID")
    if not uuid:
        morir("El perfil no trae UUID")
    destino_dir = Path.home() / "Library/MobileDevice/Provisioning Profiles"
    destino_dir.mkdir(parents=True, exist_ok=True)
    (destino_dir / f"{uuid}.mobileprovision").write_bytes(contenido)
    print(f"Perfil {nombre} instalado.", flush=True)
    return bundle, nombre, uuid


def exportar_entorno(valores: dict[str, str]) -> None:
    destino = os.environ.get("GITHUB_ENV")
    if not destino:
        return
    with open(destino, "a", encoding="utf-8") as fichero:
        for clave, valor in valores.items():
            fichero.write(f"{clave}={valor}\n")


def main() -> None:
    if len(sys.argv) != 2 or sys.argv[1] not in ("ios", "tvos"):
        morir("Uso: apple_signing.py ios|tvos")
    for clave in ("KEY_PATH", "APP_STORE_CONNECT_KEY_ID", "APP_STORE_CONNECT_ISSUER_ID"):
        if not os.environ.get(clave):
            morir(f"Falta {clave}")
    temporal = Path(os.environ.get("RUNNER_TEMP") or "/tmp") / "firma-apple"
    temporal.mkdir(parents=True, exist_ok=True)
    cert_id = preparar_certificado(temporal)
    sha1 = importar_identidad(temporal)
    bundle, nombre, uuid = preparar_perfil(sys.argv[1], cert_id, temporal)
    valores = {
        "SIGN_IDENTITY_SHA1": sha1,
        "PROFILE_NAME": nombre,
        "PROFILE_UUID": uuid,
        "BUNDLE_ID": bundle,
    }
    exportar_entorno(valores)
    # GITHUB_ENV no lo ve el paso que llama al script. Este fichero sí.
    env_local = temporal / f"firma-{sys.argv[1]}.env"
    # El paso lo carga con «source». PROFILE_NAME lleva espacios
    # («TotalPlayer CI iOS AppStore») y sin comillas bash ejecutaba «CI»
    # como orden (testflight-ios-11). GITHUB_ENV no se entrecomilla porque
    # GitHub no interpreta el valor.
    env_local.write_text("".join(f"{k}={shlex.quote(v)}\n" for k, v in valores.items()))
    os.chmod(env_local, 0o600)
    print(f"Firma lista para {bundle}.", flush=True)


if __name__ == "__main__":
    main()
