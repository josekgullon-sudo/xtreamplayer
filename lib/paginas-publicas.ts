import type { MetadataRoute } from "next";
import { SITE_URL } from "@/lib/site";

/*
 * El mapa del sitio, con la fecha en que cambió de verdad el contenido
 * de cada URL. Sin `new Date()`: esa fecha decía «todo se ha actualizado
 * ahora mismo» cada vez que Google pedía el sitemap, y dejaba de servir
 * para saber qué había cambiado.
 *
 * /player, /acceso y /proveedores/registro no están: son la cáscara del
 * reproductor y dos formularios. Siguen existiendo y enlazadas; Google
 * no tiene que indexarlas.
 */
export const PAGINAS_INDEXABLES: {
  ruta: string;
  changeFrequency: MetadataRoute.Sitemap[number]["changeFrequency"];
  priority: number;
  lastModified: string;
}[] = [
  { ruta: "/", changeFrequency: "weekly", priority: 1, lastModified: "2027-01-01" },
  { ruta: "/guias", changeFrequency: "weekly", priority: 0.85, lastModified: "2027-01-01" },
  { ruta: "/guias/lista-m3u", changeFrequency: "monthly", priority: 0.8, lastModified: "2027-01-01" },
  { ruta: "/guias/xtream", changeFrequency: "monthly", priority: 0.8, lastModified: "2027-01-01" },
  { ruta: "/guias/android-tv-fire-tv", changeFrequency: "monthly", priority: 0.8, lastModified: "2027-01-01" },
  { ruta: "/guias/samsung", changeFrequency: "monthly", priority: 0.75, lastModified: "2027-01-01" },
  { ruta: "/guias/lg", changeFrequency: "monthly", priority: 0.75, lastModified: "2027-01-01" },
  { ruta: "/guias/windows", changeFrequency: "monthly", priority: 0.75, lastModified: "2027-01-01" },
  { ruta: "/funciones", changeFrequency: "monthly", priority: 0.75, lastModified: "2026-08-22" },
  { ruta: "/proveedores", changeFrequency: "weekly", priority: 0.9, lastModified: "2026-08-21" },
  { ruta: "/precios", changeFrequency: "monthly", priority: 0.7, lastModified: "2026-08-22" },
  { ruta: "/apps", changeFrequency: "monthly", priority: 0.7, lastModified: "2026-12-27" },
  { ruta: "/apps/androidtv", changeFrequency: "monthly", priority: 0.7, lastModified: "2027-01-01" },
  { ruta: "/apps/movil", changeFrequency: "monthly", priority: 0.6, lastModified: "2027-01-01" },
  { ruta: "/faq", changeFrequency: "monthly", priority: 0.7, lastModified: "2027-01-01" },
  { ruta: "/sobre", changeFrequency: "monthly", priority: 0.6, lastModified: "2027-01-01" },
  { ruta: "/legal/terminos", changeFrequency: "yearly", priority: 0.2, lastModified: "2027-01-01" },
  { ruta: "/legal/privacidad", changeFrequency: "yearly", priority: 0.2, lastModified: "2027-01-01" },
];

export function sitemapPublico(): MetadataRoute.Sitemap {
  return PAGINAS_INDEXABLES.map((p) => ({
    url: `${SITE_URL}${p.ruta === "/" ? "/" : p.ruta}`,
    lastModified: p.lastModified,
    changeFrequency: p.changeFrequency,
    priority: p.priority,
  }));
}
