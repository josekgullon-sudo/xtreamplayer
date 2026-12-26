# TestFlight desde GitHub Actions

La firma y la subida se hacen en un Mac de GitHub (`macos-15`). No hace falta
Xcode en el Mac de quien publica.

El flujo es `.github/workflows/apple-testflight.yml`.

Mientras `main` sea la rama por defecto, GitHub no enseña el botón manual.
Se lanza empujando una etiqueta sobre el commit que ya tiene el flujo:

```bash
git tag testflight-ios-1
git push origin testflight-ios-1
```

| Etiqueta | Qué sube |
| --- | --- |
| `testflight-ios-*` | iPhone y iPad |
| `testflight-tvos-*` | Apple TV |
| `testflight-all-*` | Las dos |

Con la etiqueta, el número de compilación es el de la ejecución de GitHub.
Cuando el flujo esté en la rama por defecto, también vale
**Actions → TestFlight Apple → Run workflow**.

## Qué se elige al lanzarlo

| Campo | Valores | Por defecto |
| --- | --- | --- |
| `platform` | `ios`, `tvos`, `both` | `ios` |
| `build_number` | Un número, o vacío | El número de la ejecución (`github.run_number`) |

Si `build_number` se deja vacío, cada subida lleva un `CFBundleVersion`
distinto. TestFlight rechaza dos binarios con el mismo número.

`ios` sube `TotalPlayer` (`app.totalplayer.ios`). `tvos` sube `TotalPlayerTV`
(`app.totalplayer.tvos`). `both` hace las dos, una detrás de otra.

## Secretos del repositorio

En **Settings → Secrets and variables → Actions**, con estos nombres exactos:

| Secreto | Qué es |
| --- | --- |
| `APPLE_TEAM_ID` | El Team ID de la cuenta de Apple Developer |
| `APP_STORE_CONNECT_ISSUER_ID` | El Issuer ID de la clave de API |
| `APP_STORE_CONNECT_KEY_ID` | El Key ID de esa clave |
| `APP_STORE_CONNECT_PRIVATE_KEY` | El contenido del `.p8`, en PEM o el mismo PEM en base64 |

La clave se crea en App Store Connect → Users and Access → Integrations →
App Store Connect API. Hace falta el rol **App Manager** o **Admin**. El
fichero `.p8` solo se puede descargar una vez.

El flujo acepta el PEM tal cual (`-----BEGIN PRIVATE KEY-----`) o codificado
en base64. Lo guarda en el disco temporal del runner con permiso `600` y lo
borra al terminar, también si la subida falla.

Si falta cualquiera de los cuatro secretos, el flujo se para al principio y
dice cuál falta.

## Qué tiene que existir antes en Apple

1. La cuenta de desarrollador (99 $ al año) y el Team ID.
2. En App Store Connect, una app para `app.totalplayer.ios` y otra para
   `app.totalplayer.tvos`. El flujo sube el binario; no crea la ficha.
3. Los acuerdos de pago y la ficha fiscal, si Apple los pide antes de
   aceptar compilaciones.

La primera subida puede tardar en aparecer en TestFlight: Apple procesa el
binario y a veces pide responder el cuestionario de exportación.

## Qué hace el flujo

1. Comprueba los cuatro secretos.
2. Instala XcodeGen y genera `TotalPlayer.xcodeproj`.
3. El flujo corre en `macos-15` y elige el Xcode 26 más reciente de esa
   imagen. Apple rechaza una subida hecha con un SDK anterior.
4. Con la API de App Store Connect se crea un certificado Apple
   Distribution y un perfil App Store. Ese perfil no pide ningún aparato.
   El archivo se firma a mano con ese certificado y ese perfil.
5. Exporta con firma manual, `method` `app-store-connect` y
   `destination` `upload`. La clave `.p8`, el `.p12` y el llavero
   temporal se borran al terminar. El certificado en Apple se deja,
   porque TestFlight lo necesita mientras procesa el build.

La compilación de cada empujón (`apple-build.yml`) sigue sin firmar
(`CODE_SIGNING_ALLOWED=NO`). Este flujo es el único que firma.

## Si falla

- **Falta un secreto:** el mensaje nombra el que falta.
- **No hay perfil:** la clave no tiene permiso, o el bundle no está dado de
  alta en el equipo `APPLE_TEAM_ID`.
- **Número de compilación repetido:** lanza otra vez y deja `build_number`
  vacío, o pon uno más alto que el último subido.
- **La app no existe en App Store Connect:** créala con ese bundle antes de
  volver a lanzar.
