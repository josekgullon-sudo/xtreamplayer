import type { Metadata } from "next";
import Link from "next/link";
import GuiaPublica from "@/components/GuiaPublica";

export const metadata: Metadata = {
  title: "TOTALplayer en Windows: navegador o programa",
  description:
    "Cómo usar TOTALplayer en Windows: en el navegador, sin instalar, o con el programa de escritorio que se descarga desde totalplayer.app/exe. No incluye contenido.",
  alternates: { canonical: "/guias/windows" },
};

export default function GuiaWindowsPage() {
  return (
    <GuiaPublica
      ruta="/guias/windows"
      publicada="2026-12-27"
      modificada="2027-01-01"
      titulo="TOTALplayer en Windows"
      entradilla="En el ordenador el reproductor va fino en cualquier navegador moderno. En Windows hay además un programa de escritorio: la misma pantalla de la tele, sin barra de direcciones, y las descargas se guardan en el disco."
      captura={{
        src: "/capturas/inicio-web.webp",
        alt: "TOTALplayer en el ordenador con el catálogo de inicio",
        width: 1440,
        height: 900,
      }}
      pasos={[
        {
          titulo: "Elige navegador o programa",
          texto:
            "Si solo quieres probar, abre totalplayer.app/player en Edge, Chrome o Firefox. Si lo vas a usar a diario en este PC, el programa evita la barra del navegador y guarda lo descargado en el disco.",
        },
        {
          titulo: "Para el programa, descarga el instalador",
          texto:
            "Entra en totalplayer.app/exe. Se baja el instalador publicado. Las empresas que reparten software por directiva pueden usar el MSI en totalplayer.app/exe?msi.",
        },
        {
          titulo: "Instálalo y ábrelo",
          texto:
            "Sigue el instalador de Windows. Al abrir, el programa enseña la pantalla de tele: entra con el usuario de tu proveedor, o activa el equipo si te dieron ese camino. Si vas a abrir tu propia lista M3U o Xtream, usa el reproductor web.",
        },
        {
          titulo: "En el navegador, abre tu lista o tu acceso",
          texto:
            "En /player pulsa «Añadir lista» para una M3U o un Xtream propio. Si tu proveedor te dio usuario y contraseña de este servicio, entra por /acceso.",
        },
        {
          titulo: "Mac y Linux",
          texto:
            "No hay programa de escritorio publicado para Mac ni para Linux. En esos sistemas se usa el navegador, igual que el primer camino de esta guía.",
        },
      ]}
      faqs={[
        {
          q: "Windows SmartScreen avisa al abrir el instalador",
          a: "Es el aviso habitual de un programa que aún no tiene reputación en Microsoft. Comprueba que lo has bajado de totalplayer.app/exe y no de otro sitio.",
        },
        {
          q: "¿El programa incluye canales?",
          a: "No. Igual que la web, solo reproduce la lista o el acceso que ya tienes.",
        },
        {
          q: "Quiero la lista en el portátil y en la tele",
          a: "Entra con la misma cuenta o el mismo usuario de proveedor. El progreso de «seguir viendo» viaja entre aparatos cuando hay sesión.",
        },
      ]}
      relacionados={[
        { href: "/exe", texto: "Descargar el programa de Windows" },
        { href: "/player", texto: "Abrir el reproductor web" },
        { href: "/guias/lista-m3u", texto: "Abrir una lista M3U" },
        { href: "/apps", texto: "Todos los aparatos" },
      ]}
    >
      <p className="guia-nota">
        El instalador vive en GitHub y esta web solo redirige:{" "}
        <Link href="/exe">totalplayer.app/exe</Link>. No hace falta buscar el archivo por otro lado.
      </p>
    </GuiaPublica>
  );
}
