export const SITE_NAME = "TOTALplayer";
export const SITE_URL = process.env.NEXT_PUBLIC_SITE_URL || "https://totalplayer.app";
export const SITE_DESCRIPTION =
  "Reproductor multimedia multiplataforma para tele, móvil y navegador. Entra con el acceso de tu proveedor o abre tu propia lista. No incluye contenido.";

/*
 * Quién está detrás. Google y un visitante tienen que poder comprobarlo
 * sin adivinar: un reproductor IPTV sin responsable visible se parece
 * demasiado a las webs de contenido a escala que acaban fuera del índice.
 * El nombre es el de quien opera el servicio; no se inventa una sociedad.
 */
export const RESPONSABLE_NOMBRE = "José Carlos Gullón Vides";
export const CONTACTO_GENERAL = "hello@totalplayer.app";
export const CONTACTO_PRIVACIDAD = "privacy@totalplayer.app";
export const CONTACTO_LEGAL = "legal@totalplayer.app";
export const ADSENSE_CLIENT = process.env.NEXT_PUBLIC_ADSENSE_CLIENT || "";
/*
 * La medida de Analytics. Por defecto la de producción: un despliegue sin
 * `.env` tiene que medir igual, y Railway no siempre trae la variable.
 * Una cadena vacía la apaga, por si algún día hay que servir la web sin
 * etiqueta. El `??` no trata el vacío como ausencia: si alguien pone la
 * variable a "", no vuelve a colarse el identificador por defecto.
 */
export const GA_MEASUREMENT_ID =
  process.env.NEXT_PUBLIC_GA_MEASUREMENT_ID ?? "G-LY50031LCE";
/*
 * IndexNow: Bing, Yandex y compañía piden un fichero público cuya ruta y
 * cuyo contenido son la misma clave. No es un secreto: quien lo lee solo
 * puede avisar de URLs de este dominio, y el buscador comprueba que el
 * aviso sale de aquí. Cambiarla obliga a cambiar también el fichero en
 * `public/`.
 */
export const INDEXNOW_KEY = "e8f7ee3a8f239ab674f1a9112e8ca5cb";
