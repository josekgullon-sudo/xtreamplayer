/*
 * Dónde se mide, y dónde no.
 *
 * El identificador de GA4 vive en el layout raíz y, hasta ahora, se pintaba
 * en cualquier HTML que saliera del servidor: el `next dev` del portátil,
 * las pruebas en localhost:3101, un preview, una IP. Google Analytics
 * atribuye esas visitas al mismo flujo que totalplayer.app, así que el
 * informe se llenaba de tráfico que no es de nadie.
 *
 * El filtro es el nombre del sitio, no NODE_ENV: un `next start` en el
 * portátil también es «production» y seguiría midiendo. Solo cuenta
 * totalplayer.app. El www redirige al apex; si alguna petición se cuela
 * antes de esa redirección, tampoco se mide, para no partir las sesiones.
 */

export const HOSTS_DE_PRODUCCION = ["totalplayer.app"] as const;

/** Quita el puerto y las mayúsculas: `TotalPlayer.App:443` es el mismo sitio. */
export function normalizarHost(host: string): string {
  return host.trim().toLowerCase().replace(/:\d+$/, "").replace(/\.$/, "");
}

export function esHostDeProduccion(host: string): boolean {
  const limpio = normalizarHost(host);
  return (HOSTS_DE_PRODUCCION as readonly string[]).includes(limpio);
}

/*
 * Detrás de nginx el `Host` a veces llega como el nombre interno del
 * proceso. `x-forwarded-host` es el que vio el visitante; si hay varios,
 * el primero es el original.
 */
export function hostDePeticion(cabeceras: { get(nombre: string): string | null }): string {
  const reenviado = cabeceras.get("x-forwarded-host");
  const crudo = (reenviado || cabeceras.get("host") || "").split(",")[0] || "";
  return normalizarHost(crudo);
}

export function debeMedirEnHost(host: string): boolean {
  return esHostDeProduccion(host);
}
