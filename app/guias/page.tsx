import type { Metadata } from "next";
import Link from "next/link";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import { SITE_URL } from "@/lib/site";

export const metadata: Metadata = {
  title: "Guías: lista M3U, Xtream, Android TV, Samsung, LG y Windows",
  description:
    "Cómo abrir tu lista M3U o tu acceso Xtream en TOTALplayer, y cómo ponerlo en Android TV, Fire TV, Samsung, LG y Windows. El reproductor no incluye contenido.",
  alternates: { canonical: "/guias" },
};

const GUIAS = [
  {
    href: "/guias/lista-m3u",
    titulo: "Reproducir una lista M3U",
    pie: "Pega la URL de tu lista en el navegador y organízala por grupos, sin instalar nada.",
  },
  {
    href: "/guias/xtream",
    titulo: "Configurar Xtream Codes",
    pie: "Servidor, usuario y contraseña, o la URL get.php completa si tu proveedor te la dio así.",
  },
  {
    href: "/guias/android-tv-fire-tv",
    titulo: "Android TV y Fire TV",
    pie: "Instala la aplicación, actívala con el código o entra con tu usuario.",
  },
  {
    href: "/guias/samsung",
    titulo: "Televisor Samsung",
    pie: "Ábrelo en el navegador de la tele. La aplicación de Tizen aún no está en la tienda.",
  },
  {
    href: "/guias/lg",
    titulo: "Televisor LG",
    pie: "El mismo camino: navegador de webOS y la dirección del reproductor de tele.",
  },
  {
    href: "/guias/windows",
    titulo: "Windows",
    pie: "En el navegador o con el programa de escritorio, que se descarga desde esta web.",
  },
];

export default function GuiasPage() {
  const lista = {
    "@context": "https://schema.org",
    "@type": "ItemList",
    name: "Guías de TOTALplayer",
    itemListElement: GUIAS.map((g, i) => ({
      "@type": "ListItem",
      position: i + 1,
      name: g.titulo,
      url: `${SITE_URL}${g.href}`,
    })),
  };

  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(lista) }} />
      <SiteHeader />
      <main className="section pagina escena guia">
        <div className="container guia-caja">
          <nav className="guia-miga" aria-label="Migas de pan">
            <Link href="/">Inicio</Link>
            <span aria-hidden="true">/</span>
            <span>Guías</span>
          </nav>
          <h1 className="guia-titulo">Guías para poner tu lista en marcha</h1>
          <p className="guia-entradilla">
            Pasos reales de este reproductor: abrir una lista M3U, conectar Xtream y verlo en la tele
            o en el ordenador. Nada de esto incluye canales ni listas.
          </p>
          <ul className="guia-indice">
            {GUIAS.map((g) => (
              <li key={g.href}>
                <Link href={g.href}>
                  <b>{g.titulo}</b>
                  <span>{g.pie}</span>
                </Link>
              </li>
            ))}
          </ul>
          <p className="guia-pie-indice">
            ¿Buscas el resto de aparatos? Está en <Link href="/apps">Aplicaciones</Link>. Las dudas
            cortas, en <Link href="/faq">Ayuda</Link>.
          </p>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}
