import type { Metadata } from "next";
import Link from "next/link";
import GuiaPublica from "@/components/GuiaPublica";

export const metadata: Metadata = {
  title: "Cómo reproducir una lista M3U online",
  description:
    "Abre tu lista M3U o M3U8 en el navegador con TOTALplayer: pega la URL, espera a que carguen los grupos y reproduce. No incluye canales ni listas.",
  alternates: { canonical: "/guias/lista-m3u" },
};

export default function GuiaM3uPage() {
  return (
    <GuiaPublica
      ruta="/guias/lista-m3u"
      publicada="2026-12-27"
      modificada="2027-01-01"
      titulo="Cómo reproducir una lista M3U online"
      entradilla="Si ya tienes un archivo o un enlace M3U, el reproductor web lo abre sin instalar nada. Tú pones la lista; TOTALplayer solo la muestra."
      captura={{
        src: "/capturas/directo-web.webp",
        alt: "TV en directo de TOTALplayer con categorías, canales y guía",
        width: 1440,
        height: 900,
      }}
      pasos={[
        {
          titulo: "Ten a mano la URL de tu lista",
          texto:
            "Suele terminar en .m3u o .m3u8, o ser un enlace get.php de tu proveedor. Si te dieron usuario y contraseña de Xtream, usa la guía de Xtream: el reproductor saca más partido de esa vía que de un M3U plano.",
        },
        {
          titulo: "Abre el reproductor web",
          texto:
            "Entra en totalplayer.app/player desde el navegador del ordenador, el móvil o la tableta. No hace falta cuenta para probarlo: el modo invitado guarda la lista solo en ese navegador.",
        },
        {
          titulo: "Pulsa «Añadir lista» y elige URL M3U",
          texto:
            "Pega la dirección completa, con https si tu proveedor la sirve así. Si pegas un get.php con usuario y contraseña dentro, el reproductor lo reconoce y lo trata como Xtream.",
        },
        {
          titulo: "Espera a que carguen los grupos",
          texto:
            "Los canales, el cine y las series aparecen según lo que traiga tu lista. El nombre de cada grupo es el que puso quien te la dio; TOTALplayer no añade contenido.",
        },
        {
          titulo: "Si quieres la lista en más de un aparato",
          texto:
            "Crea una cuenta gratuita y guarda la lista en ella. En modo invitado vive solo en ese navegador y no viaja al móvil ni a la tele.",
        },
      ]}
      faqs={[
        {
          q: "La lista no se descarga",
          a: "Comprueba que la URL abre en el navegador o en VLC, que no ha caducado y que no pide un usuario distinto. Si el enlace es privado, pégalo entero, sin recortar parámetros.",
        },
        {
          q: "Veo los grupos pero un canal no arranca",
          a: "Suele ser la suscripción, el límite de conexiones o un canal caído. El reproductor reintenta por el camino de compatibilidad. Si sigue fallando, prueba ese canal en VLC para ver si el fallo es de la lista.",
        },
        {
          q: "¿Puedo subir un archivo M3U desde el disco?",
          a: "El alta pide una URL. Si tu lista es un archivo local, publícala en una dirección que el servidor pueda leer, o usa el acceso Xtream si tu proveedor te lo dio.",
        },
      ]}
      relacionados={[
        { href: "/guias/xtream", texto: "Configurar un acceso Xtream" },
        { href: "/player", texto: "Abrir el reproductor" },
        { href: "/guias/android-tv-fire-tv", texto: "Verlo en Android TV o Fire TV" },
        { href: "/faq", texto: "Preguntas frecuentes" },
      ]}
    >
      <p className="guia-nota">
        El cliente de un proveedor no pega ninguna URL: entra en{" "}
        <Link href="/acceso">Entrar con mi acceso</Link> con el usuario y la contraseña que le
        dieron. Esta guía es para quien abre su propia lista.
      </p>
    </GuiaPublica>
  );
}
