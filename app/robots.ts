import type { MetadataRoute } from "next";
import { SITE_URL } from "@/lib/site";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: [
      {
        userAgent: "*",
        allow: "/",
        /*
         * Lo privado y lo que no es una página: el panel, la administración,
         * la cuenta, el reproductor de tele empaquetado y las puertas de
         * sesión. /player se queda rastreable: es la herramienta pública
         * para abrir una lista propia, y las guías enlazan ahí.
         */
        disallow: [
          "/api/",
          "/admin",
          "/admin/",
          "/panel",
          "/panel/",
          "/cuenta",
          "/mi-cuenta",
          "/activar",
          "/tv",
          "/login",
          "/registro",
          "/recuperar",
          "/restablecer",
          "/m/",
        ],
      },
    ],
    sitemap: `${SITE_URL}/sitemap.xml`,
    host: SITE_URL.replace(/^https?:\/\//, ""),
  };
}
