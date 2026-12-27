import type { MetadataRoute } from "next";
import { SITE_URL } from "@/lib/site";

/*
 * Sin `lastModified: new Date()`. Esa fecha cambiaba en cada petición, así
 * que el sitemap decía «todo se ha actualizado ahora mismo» cada vez que
 * Google lo pedía, y dejaba de servir para saber qué había cambiado de
 * verdad.
 */
export default function sitemap(): MetadataRoute.Sitemap {
  const paginas: { ruta: string; changeFrequency: MetadataRoute.Sitemap[number]["changeFrequency"]; priority: number }[] = [
    { ruta: "/", changeFrequency: "weekly", priority: 1 },
    { ruta: "/player", changeFrequency: "weekly", priority: 0.9 },
    { ruta: "/guias", changeFrequency: "weekly", priority: 0.85 },
    { ruta: "/guias/lista-m3u", changeFrequency: "monthly", priority: 0.8 },
    { ruta: "/guias/xtream", changeFrequency: "monthly", priority: 0.8 },
    { ruta: "/guias/android-tv-fire-tv", changeFrequency: "monthly", priority: 0.8 },
    { ruta: "/guias/samsung", changeFrequency: "monthly", priority: 0.75 },
    { ruta: "/guias/lg", changeFrequency: "monthly", priority: 0.75 },
    { ruta: "/guias/windows", changeFrequency: "monthly", priority: 0.75 },
    { ruta: "/funciones", changeFrequency: "monthly", priority: 0.75 },
    { ruta: "/proveedores", changeFrequency: "weekly", priority: 0.9 },
    { ruta: "/acceso", changeFrequency: "monthly", priority: 0.8 },
    { ruta: "/proveedores/registro", changeFrequency: "monthly", priority: 0.6 },
    { ruta: "/precios", changeFrequency: "monthly", priority: 0.7 },
    { ruta: "/apps", changeFrequency: "monthly", priority: 0.7 },
    { ruta: "/apps/androidtv", changeFrequency: "monthly", priority: 0.7 },
    { ruta: "/apps/movil", changeFrequency: "monthly", priority: 0.6 },
    { ruta: "/faq", changeFrequency: "monthly", priority: 0.7 },
    { ruta: "/legal/terminos", changeFrequency: "yearly", priority: 0.2 },
    { ruta: "/legal/privacidad", changeFrequency: "yearly", priority: 0.2 },
  ];

  return paginas.map((p) => ({
    url: `${SITE_URL}${p.ruta === "/" ? "/" : p.ruta}`,
    changeFrequency: p.changeFrequency,
    priority: p.priority,
  }));
}
