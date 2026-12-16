import type { MetadataRoute } from "next";
import { siteUrl } from "../lib/site";
import { getLegalDocument } from "../lib/legal";

export const dynamic = "force-static";
export default async function sitemap(): Promise<MetadataRoute.Sitemap> {
  if (!siteUrl) return [];
  const documents = await Promise.all([getLegalDocument("terms"), getLegalDocument("privacy")]);
  const routes = ["/", "/support", "/contact", "/delete-account", ...documents.filter(document => document.status === "published").map(document => `/${document.type}`)];
  return routes.map(path => ({ url: new URL(path, siteUrl).href }));
}
