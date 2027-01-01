import type { Metadata } from "next";
import Link from "next/link";
import GuiaPublica from "@/components/GuiaPublica";

export const metadata: Metadata = {
  title: "Instalar TOTALplayer en Android TV y Fire TV",
  description:
    "Cómo poner TOTALplayer en Android TV, Google TV o un Fire TV Stick: descarga el APK, actívalo con el código o entra con tu usuario. No incluye canales.",
  alternates: { canonical: "/guias/android-tv-fire-tv" },
};

export default function GuiaAndroidTvPage() {
  return (
    <GuiaPublica
      ruta="/guias/android-tv-fire-tv"
      publicada="2026-12-27"
      modificada="2027-01-01"
      titulo="Instalar TOTALplayer en Android TV y Fire TV"
      entradilla="En un televisor con Android TV o Google TV, y en el Fire TV Stick, hay aplicación propia: icono en la tele y manejo con el mando. Todavía no está en Google Play ni en la tienda de Amazon."
      captura={{
        src: "/capturas/inicio-web.webp",
        alt: "Pantalla de inicio de TOTALplayer con el catálogo",
        width: 1440,
        height: 900,
      }}
      pasos={[
        {
          titulo: "Descarga el APK en la tele",
          texto:
            "En el Fire TV, instala Downloader y escribe totalplayer.app/apk/tv. En Android TV puedes abrir esa misma dirección en el navegador del televisor, o bajar el archivo en el móvil y pasarlo. El atajo corto existe para teclearlo con el mando.",
        },
        {
          titulo: "Permite instalar aplicaciones de fuera de la tienda",
          texto:
            "Android y Fire OS lo piden la primera vez. Es el aviso normal de un APK que no viene de la tienda. Solo hace falta concederlo para este instalador.",
        },
        {
          titulo: "Abre la aplicación",
          texto:
            "La primera pantalla enseña la MAC de ese televisor y un código de seis letras. Aún no hace falta teclear el usuario.",
        },
        {
          titulo: "Actívala",
          texto:
            "Pásale la MAC a tu proveedor para que la active, o entra desde el móvil en totalplayer.app/activar y escribe el código. Si ya tienes usuario y contraseña, también puedes entrar directamente en la tele.",
        },
        {
          titulo: "Usa el mando",
          texto:
            "Flechas para moverte, OK para entrar, ATRÁS para volver. La siguiente vez arranca en lo último que estabas viendo.",
        },
      ]}
      faqs={[
        {
          q: "Downloader no encuentra la dirección",
          a: "Escríbela sin https y sin www: totalplayer.app/apk/tv. Si la tele no tiene red, el APK no puede bajar.",
        },
        {
          q: "Mi Fire TV no deja instalar",
          a: "En Ajustes → Mi Fire TV → Opciones para desarrolladores, activa «Apps de orígenes desconocidos» para Downloader. El nombre del menú cambia según el modelo.",
        },
        {
          q: "¿Puedo usar el navegador en vez de la aplicación?",
          a: "Sí. En la tele, abre totalplayer.app/tv. Es la misma pantalla de mando. La aplicación añade icono propio y, en estos aparatos, las descargas para ver sin conexión.",
        },
      ]}
      relacionados={[
        { href: "/apps/androidtv", texto: "Página de Android TV y Fire TV" },
        { href: "/apk/tv", texto: "Descargar el APK" },
        { href: "/activar", texto: "Activar la tele con el código" },
        { href: "/guias/samsung", texto: "Si tu tele es Samsung" },
        { href: "/guias/lg", texto: "Si tu tele es LG" },
      ]}
    >
      <p className="guia-nota">
        El APK no trae canales. Sin el acceso de tu proveedor o tu propia lista, la aplicación
        se queda en la pantalla de activación. Más detalle en{" "}
        <Link href="/apps/androidtv">Android TV y Fire TV</Link>.
      </p>
    </GuiaPublica>
  );
}
