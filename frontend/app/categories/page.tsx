import type { Metadata } from "next";
import Link from "next/link";
import { CategoriesGrid } from "@/components/CategoriesGrid";
import { getServerLocale } from "@/i18n/server";
import { translate } from "@/i18n/translate";

export async function generateMetadata(): Promise<Metadata> {
  return { title: translate(await getServerLocale(), "categories.metaTitle") };
}

export default async function CategoriesPage() {
  const locale = await getServerLocale();
  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 16 }}>
      <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", gap: 12 }}>
        <h1 className="h2">{translate(locale, "home.allCategories")}</h1>
        <Link href="/" className="muted" style={{ fontSize: 14, fontWeight: 600 }}>
          {translate(locale, "categories.toHome")}
        </Link>
      </div>
      <CategoriesGrid full />
    </div>
  );
}
