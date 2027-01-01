import Link from "next/link";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import { SITE_URL, SITE_NAME } from "@/lib/site";

export type PasoGuia = { titulo: string; texto: string };
export type FaqGuia = { q: string; a: string };
export type EnlaceGuia = { href: string; texto: string };

/**
 * El armazón de una guía pública.
 *
 * Todas contestan la misma clase de búsqueda —cómo se hace X en este
 * reproductor— y tienen que leerse igual: un titular, los pasos, lo que
 * suele fallar y a dónde ir después. Si cada una inventara su maqueta,
 * el visitante que llega desde Google no reconocería el sitio.
 */
export default function GuiaPublica({
  ruta,
  titulo,
  entradilla,
  pasos,
  faqs,
  relacionados,
  captura,
  publicada,
  modificada,
  children,
}: {
  ruta: string;
  titulo: string;
  entradilla: string;
  pasos: PasoGuia[];
  faqs: FaqGuia[];
  relacionados: EnlaceGuia[];
  captura?: { src: string; alt: string; width: number; height: number };
  publicada: string;
  modificada: string;
  children?: React.ReactNode;
}) {
  const url = `${SITE_URL}${ruta}`;
  const miga = {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: [
      { "@type": "ListItem", position: 1, name: "Inicio", item: SITE_URL },
      { "@type": "ListItem", position: 2, name: "Guías", item: `${SITE_URL}/guias` },
      { "@type": "ListItem", position: 3, name: titulo, item: url },
    ],
  };
  const comoSeHace = {
    "@context": "https://schema.org",
    "@type": "HowTo",
    name: titulo,
    description: entradilla,
    inLanguage: "es",
    datePublished: publicada,
    dateModified: modificada,
    author: { "@type": "Organization", name: SITE_NAME, url: SITE_URL },
    step: pasos.map((p, i) => ({
      "@type": "HowToStep",
      position: i + 1,
      name: p.titulo,
      text: p.texto,
    })),
  };
  const faqLd =
    faqs.length > 0
      ? {
          "@context": "https://schema.org",
          "@type": "FAQPage",
          mainEntity: faqs.map((f) => ({
            "@type": "Question",
            name: f.q,
            acceptedAnswer: { "@type": "Answer", text: f.a },
          })),
        }
      : null;

  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(miga) }} />
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(comoSeHace) }} />
      {faqLd ? (
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(faqLd) }} />
      ) : null}
      <SiteHeader />
      <main className="section pagina escena guia">
        <div className="container guia-caja">
          <nav className="guia-miga" aria-label="Migas de pan">
            <Link href="/">Inicio</Link>
            <span aria-hidden="true">/</span>
            <Link href="/guias">Guías</Link>
            <span aria-hidden="true">/</span>
            <span>{titulo}</span>
          </nav>
          <h1 className="guia-titulo">{titulo}</h1>
          <p className="guia-firma">
            Guía del equipo de {SITE_NAME}. Publicada el {fechaVisible(publicada)}
            {modificada !== publicada ? ` · revisada el ${fechaVisible(modificada)}` : ""}.{" "}
            <Link href="/sobre">Quiénes somos</Link>
          </p>
          <p className="guia-entradilla">{entradilla}</p>
          <p className="guia-aviso">
            TOTALplayer es solo el reproductor: no incluye, aloja ni vende canales, películas ni listas.
            Hace falta el acceso de tu proveedor o una lista tuya y legal.
          </p>

          {captura ? (
            <figure className="guia-captura">
              <img
                src={captura.src}
                alt={captura.alt}
                width={captura.width}
                height={captura.height}
                fetchPriority="high"
              />
            </figure>
          ) : null}

          <ol className="guia-pasos">
            {pasos.map((p, i) => (
              <li key={p.titulo}>
                <span className="guia-paso-n">{i + 1}</span>
                <div>
                  <h2>{p.titulo}</h2>
                  <p>{p.texto}</p>
                </div>
              </li>
            ))}
          </ol>

          {children}

          {faqs.length > 0 ? (
            <section className="guia-faq">
              <h2>Si algo no sale</h2>
              <div className="faq-list">
                {faqs.map((f) => (
                  <details className="faq-item" key={f.q}>
                    <summary>{f.q}</summary>
                    <p>{f.a}</p>
                  </details>
                ))}
              </div>
            </section>
          ) : null}

          <nav className="guia-sigue" aria-label="Guías relacionadas">
            <h2>Sigue por aquí</h2>
            <ul>
              {relacionados.map((e) => (
                <li key={e.href}>
                  <Link href={e.href}>{e.texto}</Link>
                </li>
              ))}
            </ul>
          </nav>
        </div>
      </main>
      <SiteFooter />
    </>
  );
}

function fechaVisible(iso: string): string {
  const [y, m, d] = iso.split("-").map(Number);
  return new Date(Date.UTC(y, m - 1, d)).toLocaleDateString("es-ES", {
    day: "numeric",
    month: "long",
    year: "numeric",
    timeZone: "UTC",
  });
}
