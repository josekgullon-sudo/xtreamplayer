import type { Metadata } from "next";
import Link from "next/link";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import {
  CONTACTO_GENERAL,
  CONTACTO_LEGAL,
  CONTACTO_PRIVACIDAD,
  RESPONSABLE_NOMBRE,
  SITE_NAME,
  SITE_URL,
} from "@/lib/site";

export const metadata: Metadata = {
  title: "Sobre TOTALplayer: quién está detrás y cómo contactar",
  description:
    "TOTALplayer es un reproductor multimedia. No incluye canales ni listas. Quién opera el servicio, cómo se escriben las guías y a qué correo escribir.",
  alternates: { canonical: "/sobre" },
};

/**
 * Página de confianza. Faltaba: el pie no decía quién opera el servicio,
 * la ayuda pedía «escríbenos» sin un correo, y las guías no tenían autor.
 * No es una landing más: sin esto un revisor —humano o de Google— no
 * puede distinguir el reproductor de una web de contenido a escala.
 */
export default function SobrePage() {
  const jsonLd = {
    "@context": "https://schema.org",
    "@type": "AboutPage",
    name: `Sobre ${SITE_NAME}`,
    url: `${SITE_URL}/sobre`,
    inLanguage: "es",
    mainEntity: {
      "@type": "Organization",
      name: SITE_NAME,
      url: SITE_URL,
      email: CONTACTO_GENERAL,
      founder: { "@type": "Person", name: RESPONSABLE_NOMBRE },
    },
  };

  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(jsonLd) }} />
      <SiteHeader />
      <main className="prose">
        <h1>Sobre {SITE_NAME}</h1>
        <p>
          {SITE_NAME} es un reproductor multimedia. Reproduce la lista o el acceso que ya tienes
          —M3U, M3U8 o Xtream Codes— en la tele, el móvil y el navegador.{" "}
          <strong>No incluye, no aloja y no vende canales, películas, series ni listas.</strong>{" "}
          Tampoco recomienda proveedores.
        </p>

        <h2>Quién está detrás</h2>
        <p>
          El servicio lo opera {RESPONSABLE_NOMBRE}. No hay una redacción anónima ni un catálogo
          de páginas escritas para posicionar: la web pública explica el producto que se usa
          de verdad en <Link href="/player">el reproductor</Link>, en las{" "}
          <Link href="/apps">aplicaciones</Link> y en el panel de proveedores.
        </p>

        <h2>Qué no somos</h2>
        <ul>
          <li>No somos un proveedor de televisión ni un servicio de contenidos.</li>
          <li>No publicamos listas de ejemplo con canales reales.</li>
          <li>No vendemos reseñas, ni mostramos valoraciones que no existan.</li>
        </ul>
        <p>
          El detalle legal está en los <Link href="/legal/terminos">términos de uso</Link> y en
          la <Link href="/legal/privacidad">política de privacidad</Link>.
        </p>

        <h2>Cómo se escriben las guías</h2>
        <p>
          Las <Link href="/guias">guías</Link> describen pasos que se pueden hacer hoy en este
          reproductor: abrir una lista, conectar Xtream, instalar el APK, usar el navegador de
          una Samsung o de una LG, bajar el programa de Windows. Si un camino todavía no está
          en una tienda, se dice. Si un aparato no admite un archivo, también.
        </p>
        <p>
          No se cambia la fecha de una guía para que parezca nueva. La fecha de publicación y
          la de revisión salen en cada guía y en el sitemap, y solo se mueven cuando cambia el
          texto.
        </p>

        <h2>Contacto</h2>
        <p>
          Escríbenos. No hay formulario: un correo deja rastro y se puede contestar.
        </p>
        <ul>
          <li>
            Consultas generales: <a href={`mailto:${CONTACTO_GENERAL}`}>{CONTACTO_GENERAL}</a>
          </li>
          <li>
            Privacidad y derechos sobre tus datos:{" "}
            <a href={`mailto:${CONTACTO_PRIVACIDAD}`}>{CONTACTO_PRIVACIDAD}</a>
          </li>
          <li>
            Avisos legales y derechos de autor:{" "}
            <a href={`mailto:${CONTACTO_LEGAL}`}>{CONTACTO_LEGAL}</a>
          </li>
        </ul>
        <p>
          Si eres cliente de un proveedor, el primer contacto para tu usuario, tu lista o un
          corte es ese proveedor: nosotros no tenemos sus claves ni su catálogo.
        </p>
      </main>
      <SiteFooter />
    </>
  );
}
