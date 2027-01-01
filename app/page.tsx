import Link from "next/link";
import type { Metadata } from "next";
import SiteHeader from "@/components/SiteHeader";
import SiteFooter from "@/components/SiteFooter";
import AdSlot from "@/components/AdSlot";
import Icon from "@/components/Icon";
import LogoAparato from "@/components/LogoAparato";
import EscaparateCapturas from "@/components/EscaparateCapturas";
import BarraAviso from "@/components/BarraAviso";
import { listPlans } from "@/lib/provider";
import { euros } from "@/lib/dinero";
import { SITE_NAME, SITE_URL, SITE_DESCRIPTION } from "@/lib/site";

/*
 * Lo que se anuncia arriba del todo.
 *
 * Cuando cambie el texto hay que subirle la versión: quien cerró el aviso
 * anterior tiene que ver el nuevo, y con una bandera suelta cerrar uno sería
 * cerrarlos todos para siempre.
 */
const AVISO = {
  version: "descargas-1",
  texto: "Nuevo: guarda películas y episodios en el aparato y míralos sin conexión.",
  accion: "En qué aparatos",
  href: "/apps",
};

export const metadata: Metadata = {
  title: "Reproductor multimedia para tele, móvil y navegador",
  description:
    "TOTALplayer es un reproductor multimedia multiplataforma. Entra con el acceso que te dio tu proveedor o abre tu propia lista y mira en la tele, el móvil y el navegador. No incluye contenido.",
  alternates: { canonical: "/" },
};

/* Los precios salen de la base: escritos aquí acabarían distintos de los que
   se cobran en /precios y en el panel */
export const dynamic = "force-dynamic";

const FAQS = [
  {
    q: "¿Qué es TOTALplayer?",
    a: "TOTALplayer es un reproductor multimedia genérico, como VLC: reproduce las listas y el acceso que ya tienes, en la tele, el móvil y el navegador. No proporciona, aloja ni vende ningún canal, película ni lista.",
  },
  {
    q: "Me ha dado acceso mi proveedor. ¿Por dónde entro?",
    a: "Pulsa «Entrar con mi acceso» e introduce el usuario y la contraseña que te dieron. Tu lista se carga sola: no tienes que pegar ninguna dirección ni configurar el servidor.",
  },
  {
    q: "¿TOTALplayer incluye canales o contenido?",
    a: "No. Es solo un reproductor. Necesitas el acceso de tu proveedor o una lista propia y legal. Nosotros no vendemos ni incluimos contenido.",
  },
  {
    q: "¿Funciona en mi tele y en el móvil?",
    a: "Sí. Hay aplicación para Android TV, Google TV y Fire TV; en Samsung, LG y otras teles se abre desde el navegador; en el móvil y en el ordenador, también. En /apps está el paso a paso de cada aparato.",
  },
  {
    q: "Soy proveedor. ¿Qué me ofrece?",
    a: "Un reproductor con tu marca para tus clientes, panel para altas y revendedores, prueba de 7 días sin tarjeta y planes por tramo de clientes. El alta está en /proveedores/registro.",
  },
  {
    q: "¿Puedo usarlo con mi propia lista?",
    a: "Sí. En el reproductor web puedes abrir una lista M3U o un acceso Xtream propio, sin registro. El modo invitado guarda la lista solo en tu navegador.",
  },
  {
    q: "¿Es seguro introducir mis datos?",
    a: "Si entras con el usuario de tu proveedor, la dirección de su servidor no llega a tu aparato: la resuelve nuestro servidor en cada petición. En modo invitado, tu lista se queda en el navegador.",
  },
  {
    q: "Mi lista no se reproduce, ¿qué hago?",
    a: "Comprueba que el acceso sigue activo. Si un canal no carga, el reproductor reintenta por el camino de compatibilidad. Si sigue fallando, el diagnóstico de Ajustes dice si el fallo es del servidor o del aparato.",
  },
];

const faqJsonLd = {
  "@context": "https://schema.org",
  "@type": "FAQPage",
  mainEntity: FAQS.map((f) => ({
    "@type": "Question",
    name: f.q,
    acceptedAnswer: { "@type": "Answer", text: f.a },
  })),
};

/* La aplicación se describe aquí, no en el layout: si iba en todas las
   páginas, el 404 y el panel también se presentaban como el reproductor. */
const appJsonLd = {
  "@context": "https://schema.org",
  "@type": "WebApplication",
  name: SITE_NAME,
  url: SITE_URL,
  applicationCategory: "MultimediaApplication",
  operatingSystem: "Web",
  description: SITE_DESCRIPTION,
  offers: { "@type": "Offer", price: "0", priceCurrency: "EUR" },
  featureList: [
    "Reproducción de listas M3U y M3U8",
    "Compatible con Xtream Codes API",
    "TV en directo, películas y series",
    "EPG (guía de programación)",
    "Favoritos y búsqueda instantánea",
    "Sin instalación, funciona en el navegador",
  ],
};

export default function HomePage() {
  const planes = listPlans();
  const primeros = planes.slice(0, 4);

  return (
    <>
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(appJsonLd) }} />
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: JSON.stringify(faqJsonLd) }} />
      <BarraAviso aviso={AVISO} />
      <SiteHeader />
      <main className="home">
        {/*
          El primer golpe de vista tiene que contestar tres cosas sin bajar:
          qué es esto, por dónde entra el cliente y por dónde entra el
          proveedor. Debajo, capturas reales de la aplicación: un dibujo de
          rectángulos no convencía a quien abría esto en el móvil.
        */}
        <section className="hero escena">
          <div className="container">
            <div className="hero-copy">
              <h1>
                Reproductor multimedia para todas tus pantallas
              </h1>
              <p className="sub">
                Tele en directo, cine y series, en la tele, el móvil y el navegador.
                Entras con el acceso de tu proveedor o con tu propia lista.
                No incluye contenido.
              </p>

              <div className="hero-cta">
                <Link href="/acceso" className="btn btn-primary btn-lg">
                  <Icon name="users" size={18} /> Entrar con mi acceso
                </Link>
                <Link href="/proveedores/registro" className="btn btn-ghost btn-lg">
                  Soy proveedor
                </Link>
              </div>

              <p className="hero-note">
                <span>¿Tienes tu propia lista? <Link href="/player">Ábrela en el navegador</Link></span>
                <span>¿Ya eres proveedor? <Link href="/acceso?rol=proveedor">Entra al panel</Link></span>
              </p>
            </div>

            <div className="hero-visual">
              <EscaparateCapturas />
              <p className="maqueta-nota">
                Vídeo y capturas de la aplicación con catálogo ficticio. TOTALplayer es un
                reproductor: no proporciona, aloja ni vende canales, películas ni listas.
              </p>
            </div>
          </div>
        </section>

        <section className="compat">
          <div className="container">
            <p className="compat-t">Compatible con</p>
            <div className="compat-marcas">
              <div className="compat-fila">
                <span className="marca">
                  <LogoAparato nombre="android" size={18} /> Android TV
                </span>
                <span className="marca">
                  <LogoAparato nombre="google" size={18} /> Google TV
                </span>
                <span className="marca">
                  <LogoAparato nombre="fuego" size={18} /> Fire TV
                </span>
                <span className="marca marca-nombre">
                  <span className="marca-samsung">Samsung</span>
                </span>
                <span className="marca marca-nombre">
                  <span className="marca-lg">LG</span>
                </span>
              </div>
              <div className="compat-fila">
                <span className="marca">
                  <LogoAparato nombre="android" size={18} /> Android
                </span>
                <span className="marca">
                  <LogoAparato nombre="apple" size={18} /> iPhone y iPad
                </span>
                <span className="marca">
                  <LogoAparato nombre="windows" size={18} /> Windows
                </span>
                <span className="marca">
                  <LogoAparato nombre="apple" size={18} /> Mac
                </span>
                <span className="marca">
                  <LogoAparato nombre="linux" size={18} /> Linux
                </span>
              </div>
            </div>
            <p className="compat-pie">
              <Link href="/apps">Cómo se pone en cada aparato</Link>
              {" · "}
              <Link href="/guias">Guías paso a paso</Link>
            </p>
          </div>
        </section>

        {/*
          Dos bloques partidos, no otra fila de tarjetas iguales.
          El de directo enseña la guía; el de cine, el reproductor. Así se
          ve el producto y se lee qué hace, en vez de seis recuadros con
          el mismo peso.
        */}
        <section className="section home-partido" id="caracteristicas">
          <div className="container home-partido-rejilla">
            <div className="home-partido-copy">
              <h2>TV en directo y guía sin esperas</h2>
              <p className="section-sub">
                El directo se abre con la lista de canales, la categoría y lo que echan ahora.
              </p>
              <ul className="home-puntos">
                <li>
                  <b>Cambio de canal rápido</b>
                  <span>Pasas de un canal a otro sin volver al menú de inicio.</span>
                </li>
                <li>
                  <b>Categorías y favoritos</b>
                  <span>Filtras la lista y dejas a mano lo que ves cada día.</span>
                </li>
                <li>
                  <b>Guía en curso</b>
                  <span>Ves qué hay ahora y qué viene después, canal a canal.</span>
                </li>
              </ul>
            </div>
            <figure className="home-partido-marco">
              <img
                src="/capturas/directo-web.webp"
                alt="TV en directo de TOTALplayer con categorías, canales, guía y el canal en emisión"
                width={1440}
                height={900}
                loading="lazy"
              />
            </figure>
          </div>
        </section>

        <section className="section section-banda home-partido home-partido-inv">
          <div className="container home-partido-rejilla">
            <figure className="home-partido-marco">
              <img
                src="/capturas/reproductor.webp"
                alt="Reproductor de TOTALplayer con la película en marcha y los mandos"
                width={1440}
                height={900}
                loading="lazy"
              />
            </figure>
            <div className="home-partido-copy">
              <h2>Cine, series y «Seguir viendo»</h2>
              <p className="section-sub">
                Empiezas un título en un aparato y lo retomas en otro, con el audio y los subtítulos a mano.
              </p>
              <ul className="home-puntos">
                <li>
                  <b>Audio y subtítulos</b>
                  <span>Eliges pista e idioma desde los mandos, sin salir de la película.</span>
                </li>
                <li>
                  <b>Progreso entre tele, móvil y web</b>
                  <span>Lo que dejas a medias en un aparato sigue en el siguiente.</span>
                </li>
                <li>
                  <b>Lista propia sin cuenta obligatoria</b>
                  <span>Abres tu M3U o tu acceso Xtream en el navegador, en modo invitado.</span>
                </li>
              </ul>
            </div>
          </div>
        </section>

        {/* Quedan tres cosas del día a día que no caben en los dos bloques
            de arriba. Van en tarjetas, sí, pero ya no son la página entera. */}
        <section className="section home-resto">
          <div className="container">
            <div className="features-grid">
              <article className="feature-card">
                <div className="feature-icon">
                  <Icon name="clock" size={22} />
                </div>
                <h3>Perfiles de la casa</h3>
                <p>
                  Cada persona con su historial. El perfil infantil va aparte, para que el
                  catálogo de mayores no quede a un toque.
                </p>
              </article>
              <article className="feature-card destacada">
                <div className="feature-card-cab">
                  <div className="feature-icon">
                    <Icon name="lock" size={22} />
                  </div>
                  <span className="feature-sello">Privacidad</span>
                </div>
                <h3>El servidor no viaja al aparato</h3>
                <p>
                  Si entras con el acceso de tu proveedor, la dirección de su servidor se queda
                  en el nuestro. Tu aparato recibe el vídeo, no las llaves.
                </p>
                <Link href="/faq" className="feature-mas">
                  Más información →
                </Link>
              </article>
              <article className="feature-card">
                <div className="feature-icon">
                  <Icon name="shield" size={22} />
                </div>
                <h3>Si algo falla, se dice quién</h3>
                <p>
                  Ajustes distingue si no contesta el servidor o si este aparato no entiende el
                  formato. Menos llamadas a ciegas.
                </p>
              </article>
            </div>
          </div>
        </section>

        <AdSlot slot="home-mid" />

        <section className="section home-pasos" id="como-funciona">
          <div className="container">
            <h2 className="section-title">Empieza en tres pasos</h2>
            <p className="section-sub">Elige tu puerta. El resto lo hace el reproductor.</p>
            <ol className="steps">
              <li className="step">
                <div className="step-num">01</div>
                <h3>Entra por tu puerta</h3>
                <p>
                  Cliente: usuario y contraseña de tu proveedor. Lista propia: ábrela en el
                  reproductor. Proveedor: crea la cuenta y el panel.
                </p>
              </li>
              <li className="step">
                <div className="step-num">02</div>
                <h3>Elige dónde ver</h3>
                <p>
                  Tele, móvil, tableta u ordenador. En casi todos se abre sin instalar nada; en
                  Android TV y Fire TV hay aplicación.
                </p>
              </li>
              <li className="step">
                <div className="step-num">03</div>
                <h3>Dale al play</h3>
                <p>
                  Directo, cine, series, guía y favoritos. Lo que dejas a medias en un aparato
                  sigue en otro.
                </p>
              </li>
            </ol>
          </div>
        </section>

        <section className="section home-b2b" id="proveedores">
          <div className="container">
            <div className="home-b2b-caja">
              <p className="home-b2b-etiq">Para proveedores · B2B</p>
              <h2 className="section-title">El reproductor con tu marca</h2>
              <p className="section-sub">
                Panel para tus clientes, precio por tramo y siete días de prueba, sin tarjeta.
              </p>
              <div className="home-planes">
                {primeros.map((p) => {
                  const elegido = p.id === "basic";
                  return (
                    <article key={p.id} className={`home-plan${elegido ? " elegido" : ""}`}>
                      {elegido && <span className="home-plan-sello">Más elegido</span>}
                      <h3>{p.name}</h3>
                      <p className="home-plan-precio">
                        {euros(p.price_month / 100, 0)}
                        <span>/mes</span>
                      </p>
                      <p className="home-plan-cupo">
                        Hasta {p.max_customers.toLocaleString("es-ES")} clientes
                      </p>
                    </article>
                  );
                })}
              </div>
              <div className="home-planes-cta">
                <Link href="/proveedores/registro" className="btn btn-primary btn-lg">
                  Empezar prueba gratis
                </Link>
                <Link href="/precios" className="btn btn-ghost btn-lg">
                  Ver todos los planes
                </Link>
              </div>
              <p className="hero-note" style={{ textAlign: "center" }}>
                Marca propia, revendedores, importación y API desde el primer día ·{" "}
                <Link href="/proveedores">Qué incluye</Link>
              </p>
            </div>
          </div>
        </section>

        <section className="section" id="descargas">
          <div className="container">
            <h2 className="section-title">Descargas y accesos</h2>
            <p className="section-sub">Elige el aparato. En muchos no hay nada que instalar.</p>
            <div className="home-descargas">
              <Link href="/apps/androidtv" className="home-descarga">
                <LogoAparato nombre="android" size={22} />
                <b>Android TV y Fire TV</b>
                <small>Aplicación propia, con icono en la tele</small>
              </Link>
              <Link href="/apps/movil" className="home-descarga">
                <LogoAparato nombre="android" size={22} />
                <b>Móvil y tableta</b>
                <small>Android, iPhone y iPad</small>
              </Link>
              <Link href="/apps#navegador" className="home-descarga">
                <Icon name="globe" size={22} />
                <b>Samsung, LG y web</b>
                <small>Desde el navegador, sin tienda</small>
              </Link>
              <Link href="/apps" className="home-descarga">
                <LogoAparato nombre="windows" size={22} />
                <b>Windows y el resto</b>
                <small>Cómo se pone en cada aparato</small>
              </Link>
            </div>
          </div>
        </section>

        <section className="section home-guias" id="guias">
          <div className="container">
            <h2 className="section-title">Guías para empezar</h2>
            <p className="section-sub">
              Cómo abrir tu lista y cómo ponerlo en cada aparato. Sin rodeos y sin contenido incluido.
            </p>
            <div className="home-guias-rejilla">
              <Link href="/guias/lista-m3u" className="home-guia">
                <b>Lista M3U</b>
                <span>Pega la URL y reprodúcela en el navegador.</span>
              </Link>
              <Link href="/guias/xtream" className="home-guia">
                <b>Xtream Codes</b>
                <span>Servidor, usuario y contraseña, o la URL get.php.</span>
              </Link>
              <Link href="/guias/android-tv-fire-tv" className="home-guia">
                <b>Android TV y Fire TV</b>
                <span>APK, código de activación y mando.</span>
              </Link>
              <Link href="/guias/samsung" className="home-guia">
                <b>Samsung y LG</b>
                <span>Desde el navegador de la tele, en /tv.</span>
              </Link>
              <Link href="/guias/windows" className="home-guia">
                <b>Windows</b>
                <span>Navegador o programa de escritorio.</span>
              </Link>
              <Link href="/guias" className="home-guia">
                <b>Todas las guías</b>
                <span>El índice, con lo que suele fallar en cada paso.</span>
              </Link>
            </div>
          </div>
        </section>

        <section className="section section-banda home-faq" id="faq">
          <div className="container home-faq-rejilla">
            <div className="home-faq-copy">
              <h2 className="section-title">Preguntas frecuentes</h2>
              <p className="section-sub">Lo que más se pregunta antes de entrar.</p>
              <p className="compat-pie">
                <Link href="/faq">Ver todas las preguntas</Link>
              </p>
            </div>
            <div className="faq-list">
              {FAQS.map((f) => (
                <details className="faq-item" key={f.q}>
                  <summary>{f.q}</summary>
                  <p>{f.a}</p>
                </details>
              ))}
            </div>
          </div>
        </section>

        <section className="section home-cierre">
          <div className="container">
            <div className="home-cierre-tarjeta">
              <h2 className="section-title">Entra y empieza a ver</h2>
              <p className="section-sub">Cliente, lista propia o proveedor: cada uno por su puerta.</p>
              <div className="hero-cta" style={{ justifyContent: "center" }}>
                <Link href="/acceso" className="btn btn-primary btn-lg">
                  <Icon name="users" size={18} /> Entrar con mi acceso
                </Link>
                <Link href="/proveedores/registro" className="btn btn-ghost btn-lg">
                  Alta de proveedor
                </Link>
              </div>
            </div>
          </div>
        </section>
      </main>
      <SiteFooter />
    </>
  );
}
