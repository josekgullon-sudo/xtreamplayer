import type { MetadataRoute } from "next";
import { sitemapPublico } from "@/lib/paginas-publicas";

export default function sitemap(): MetadataRoute.Sitemap {
  return sitemapPublico();
}
