import type { Metadata, Viewport } from "next";
import { headers } from "next/headers";
import Script from "next/script";
import "./globals.css";
import TvModeProvider from "@/components/TvModeProvider";
import TvHint from "@/components/TvHint";
import { SITE_NAME, SITE_URL, SITE_DESCRIPTION, ADSENSE_CLIENT, GA_MEASUREMENT_ID } from "@/lib/site";
import { debeMedirEnHost, hostDePeticion } from "@/lib/analitica";

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: {
    default: `${SITE_NAME} — Reproductor multimedia para tele, móvil y navegador`,
    template: `%s | ${SITE_NAME}`,
  },
  description: SITE_DESCRIPTION,
  keywords: [
    "reproductor iptv online",
    "iptv web player",
    "xtream codes player",
    "reproductor m3u online",
    "ver iptv en el navegador",
    "iptv player gratis",
    "m3u8 player online",
    "lista m3u reproductor",
  ],
  alternates: { canonical: "/" },
  openGraph: {
    type: "website",
    siteName: SITE_NAME,
    title: `${SITE_NAME} — Reproductor multimedia para tele, móvil y navegador`,
    description: SITE_DESCRIPTION,
    url: SITE_URL,
    locale: "es_ES",
    images: [{ url: "/capturas/inicio-web.webp", width: 1440, height: 900, alt: "TOTALplayer en el navegador" }],
  },
  twitter: {
    card: "summary_large_image",
    title: `${SITE_NAME} — Reproductor multimedia`,
    description: SITE_DESCRIPTION,
  },
  robots: { index: true, follow: true },
  manifest: "/manifest.webmanifest",
  /*
   * Instalada en un iPhone, se abre a pantalla completa y sin la barra de
   * Safari. Es la única vía en Apple —su tienda no admite reproductores IPTV
   * genéricos— y sin estas tres líneas «Añadir a pantalla de inicio» dejaba
   * un acceso directo que abría el navegador de siempre.
   */
  appleWebApp: {
    capable: true,
    title: SITE_NAME,
    statusBarStyle: "black-translucent",
  },
};

export const viewport: Viewport = {
  themeColor: "#08080a",
  width: "device-width",
  initialScale: 1,
  /* En un móvil con muesca, el vídeo llega hasta el borde en vez de dejar
     dos franjas negras a los lados */
  viewportFit: "cover",
};

/*
 * El identificador acaba dentro de un <script>. Si alguien pone en el
 * entorno algo que no sea G- y letras o números, no se pinta: un valor
 * con comillas cerraría la cadena y ejecutaría lo que viniera detrás.
 */
const GA_ID = /^G-[A-Z0-9]+$/.test(GA_MEASUREMENT_ID) ? GA_MEASUREMENT_ID : "";

const JSON_LD = {
  "@context": "https://schema.org",
  "@graph": [
    {
      "@type": "Organization",
      name: SITE_NAME,
      url: SITE_URL,
      logo: `${SITE_URL}/icono-512.png`,
    },
    {
      "@type": "WebSite",
      name: SITE_NAME,
      url: SITE_URL,
      inLanguage: "es",
      description: SITE_DESCRIPTION,
      publisher: { "@type": "Organization", name: SITE_NAME, url: SITE_URL },
    },
    {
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
    },
  ],
};

export default async function RootLayout({ children }: { children: React.ReactNode }) {
  /*
   * La etiqueta no se pinta si esta petición no viene del dominio público.
   * El layout es de servidor: el HTML de localhost, de un preview o de las
   * pruebas sale sin gtag, y Google no llega a enterarse de esas visitas.
   * El identificador se conserva: en totalplayer.app se mide igual que antes.
   */
  const medir = Boolean(GA_ID) && debeMedirEnHost(hostDePeticion(await headers()));

  return (
    <html lang="es">
      <body>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: JSON.stringify(JSON_LD) }}
        />
        {ADSENSE_CLIENT ? (
          <Script
            async
            src={`https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=${ADSENSE_CLIENT}`}
            crossOrigin="anonymous"
            strategy="afterInteractive"
          />
        ) : null}
        {medir ? (
          <>
            {/* afterInteractive: la página se pinta primero y la medida
                llega después. Cargarla antes retrasaba el primer golpe de
                vista por un script que el visitante no necesita para ver. */}
            <Script
              src={`https://www.googletagmanager.com/gtag/js?id=${GA_ID}`}
              strategy="afterInteractive"
            />
            <Script id="ga4" strategy="afterInteractive">
              {`window.dataLayer=window.dataLayer||[];function gtag(){dataLayer.push(arguments);}gtag('js',new Date());gtag('config','${GA_ID}');`}
            </Script>
          </>
        ) : null}
        <TvModeProvider>
          {children}
          <TvHint />
        </TvModeProvider>
      </body>
    </html>
  );
}
