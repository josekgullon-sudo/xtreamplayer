import type { Metadata } from "next";
import Link from "next/link";
import GuiaPublica from "@/components/GuiaPublica";

export const metadata: Metadata = {
  title: "Ver TOTALplayer en un televisor Samsung",
  description:
    "Cómo abrir TOTALplayer en una Smart TV Samsung: desde el navegador de la tele, con el mando. La aplicación Tizen está hecha y aún no está publicada en la tienda.",
  alternates: { canonical: "/guias/samsung" },
};

export default function GuiaSamsungPage() {
  return (
    <GuiaPublica
      ruta="/guias/samsung"
      publicada="2026-12-27"
      modificada="2027-01-01"
      titulo="Ver TOTALplayer en un televisor Samsung"
      entradilla="Las teles Samsung no llevan Android. Hoy se usa el navegador que ya trae el televisor. La aplicación Tizen está hecha y espera publicación en la tienda de Samsung: no hay un archivo que instalar por tu cuenta."
      captura={{
        src: "/capturas/directo-web.webp",
        alt: "TV en directo de TOTALplayer, la misma pantalla que se abre en el televisor",
        width: 1440,
        height: 900,
      }}
      pasos={[
        {
          titulo: "Abre el navegador de la tele",
          texto:
            "En el menú de aplicaciones de Tizen busca Internet o el navegador. Si no aparece, instálalo desde la tienda de Samsung: es el navegador oficial, no hace falta otro.",
        },
        {
          titulo: "Escribe la dirección del reproductor de tele",
          texto:
            "Entra en totalplayer.app/tv. Esa ruta abre la pantalla pensada para el mando: letra grande, foco visible y el botón ATRÁS del mando para volver.",
        },
        {
          titulo: "Activa o entra",
          texto:
            "Verás la MAC y un código. Tu proveedor puede activar la MAC, o tú escribes el código en totalplayer.app/activar desde el móvil. Si ya tienes usuario y contraseña, entra con ellos en la tele.",
        },
        {
          titulo: "Deja el acceso a mano",
          texto:
            "Añade la página a favoritos o a la pantalla de inicio del navegador, si tu modelo lo permite. Así no hay que teclear la dirección cada vez con el mando.",
        },
      ]}
      faqs={[
        {
          q: "¿Hay aplicación en la tienda de Samsung?",
          a: "Todavía no. La aplicación Tizen existe y está pendiente de publicarse. Mientras tanto, el navegador es el camino que funciona hoy.",
        },
        {
          q: "El mando no mueve el foco",
          a: "Asegúrate de estar en /tv y no en la portada de la web. La portada está pensada para el dedo y el ratón; /tv está pensada para el mando.",
        },
        {
          q: "¿Sirve un Fire TV Stick enchufado a la Samsung?",
          a: "Sí. En ese caso la tele hace de pantalla y quien ejecuta el reproductor es el Fire TV. Sigue la guía de Android TV y Fire TV.",
        },
        {
          q: "El navegador de Tizen no abre la página o se cierra",
          a: "En modelos anteriores a 2017 el navegador de Samsung se queda corto con el vídeo. Prueba a borrar el historial del navegador, o enchufa un Fire TV Stick o un Chromecast con Google TV y usa la aplicación de Android.",
        },
      ]}
      relacionados={[
        { href: "/tv", texto: "Abrir el reproductor de tele" },
        { href: "/guias/lg", texto: "Si tu tele es LG" },
        { href: "/guias/android-tv-fire-tv", texto: "Android TV y Fire TV" },
        { href: "/apps", texto: "Todos los aparatos" },
      ]}
    >
      <p className="guia-nota">
        En Tizen no se instala un APK ni un archivo .wgt por tu cuenta: Smart Hub solo admite lo
        que publica la tienda de Samsung. El mando de estas teles mueve el foco con las flechas
        del pad circular, no con un puntero. Si el modelo es de 2016 o anterior y el navegador
        no reproduce, el apaño real es un Fire TV Stick, no buscar un instalador. No descargues
        un APK pensando que es para esta tele: ese archivo es para Android. En{" "}
        <Link href="/apps">Aplicaciones</Link> está cada aparato con su camino.
      </p>
    </GuiaPublica>
  );
}
