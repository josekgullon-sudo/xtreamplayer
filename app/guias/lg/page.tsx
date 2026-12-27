import type { Metadata } from "next";
import Link from "next/link";
import GuiaPublica from "@/components/GuiaPublica";

export const metadata: Metadata = {
  title: "Ver TOTALplayer en un televisor LG",
  description:
    "Cómo abrir TOTALplayer en una Smart TV LG webOS desde el navegador, con el mando. La aplicación webOS está hecha y aún no está publicada en la tienda.",
  alternates: { canonical: "/guias/lg" },
};

export default function GuiaLgPage() {
  return (
    <GuiaPublica
      ruta="/guias/lg"
      titulo="Ver TOTALplayer en un televisor LG"
      entradilla="Las teles LG usan webOS, no Android. Hoy se abre el reproductor en el navegador de la tele. La aplicación webOS está hecha y espera publicación en la tienda de LG."
      captura={{
        src: "/capturas/directo-web.webp",
        alt: "TV en directo de TOTALplayer, usable con el mando del televisor",
        width: 1440,
        height: 900,
      }}
      pasos={[
        {
          titulo: "Abre el navegador de webOS",
          texto:
            "En el lanzador de LG entra en el navegador web. Si no lo ves, búscalo en la LG Content Store: es el navegador del sistema.",
        },
        {
          titulo: "Entra en el reproductor de tele",
          texto:
            "Escribe totalplayer.app/tv. No uses la portada: /tv es la pantalla de letra grande, pensada para las flechas y el OK del mando Magic o el mando clásico.",
        },
        {
          titulo: "Activa la tele o entra con tu usuario",
          texto:
            "La pantalla muestra la MAC y un código de seis letras. El proveedor puede activar la MAC; tú puedes escribir el código en totalplayer.app/activar desde el móvil. Con usuario y contraseña también se entra en la propia tele.",
        },
        {
          titulo: "Guarda el acceso",
          texto:
            "Si el navegador de tu modelo deja anclar o marcar la página, hazlo. Teclear la URL con el mando cada vez es lo que más cansa de este camino.",
        },
      ]}
      faqs={[
        {
          q: "¿Está en la tienda de LG?",
          a: "Todavía no. La aplicación webOS está hecha y pendiente de publicarse. El navegador es lo que se puede usar hoy.",
        },
        {
          q: "El puntero del mando Magic no acierta",
          a: "En /tv el foco se mueve con las flechas. Si el puntero molesta, usa las flechas del mando: el botón ATRÁS vuelve a la pantalla anterior.",
        },
        {
          q: "¿Puedo poner un Fire TV o un Chromecast con Google TV?",
          a: "Sí. Entonces sigues la guía de Android TV y Fire TV. La LG solo muestra la imagen.",
        },
      ]}
      relacionados={[
        { href: "/tv", texto: "Abrir el reproductor de tele" },
        { href: "/guias/samsung", texto: "Si tu tele es Samsung" },
        { href: "/guias/android-tv-fire-tv", texto: "Android TV y Fire TV" },
        { href: "/apps", texto: "Todos los aparatos" },
      ]}
    >
      <p className="guia-nota">
        Un APK no se instala en webOS. Si alguien te pasa totalplayer.app/apk/tv, ese archivo es
        para Android TV y Fire TV. En LG, <Link href="/tv">abre /tv</Link>.
      </p>
    </GuiaPublica>
  );
}
