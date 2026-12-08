"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { getCategories, getCategory360, CATEGORY_360_HREF, type Category, type Category360 } from "@/services/categories";
import { useT } from "@/i18n/I18nProvider";
import { categoryName } from "@/lib/format";

/**
 * full — все категории плитками (страница /categories): на мобильном 2 колонки
 * вместо горизонтальной ленты, как на главной.
 */
export function CategoriesGrid({ full = false }: { full?: boolean } = {}) {
  const [categories, setCategories] = useState<Category[]>([]);
  const { t, tp, locale } = useT();
  const [loading, setLoading] = useState(true);
  const [cat360, setCat360] = useState<Category360 | null>(null);

  useEffect(() => {
    Promise.all([
      getCategories().then(setCategories).catch(() => setCategories([])),
      getCategory360().then(setCat360).catch(() => setCat360(null)),
    ]).finally(() => setLoading(false));
  }, []);

  // «Объявления 360°» всегда первая; на главной её можно скрыть в админке, в полном списке — видна всегда
  const show360 = !!cat360 && (full || cat360.showOnHome);

  if (loading) {
    return (
      <div className={full ? "categories-grid-all" : "categories-grid"} style={{ display: "grid", gridTemplateColumns: "repeat(4, minmax(0, 1fr))", gap: 12 }}>
        {Array.from({ length: 8 }).map((_, i) => (
          <div key={i} className="skeleton" style={{ height: 90 }} />
        ))}
      </div>
    );
  }

  if (categories.length === 0 && !show360) {
    return (
      <div className="card" style={{ color: "var(--muted)", textAlign: "center", padding: 32 }}>
        {t("home.noCategories")}
      </div>
    );
  }

  return (
    <>
    <style>{full ? `
      @media (max-width: 900px) {
        .categories-grid-all { grid-template-columns: repeat(3, minmax(0, 1fr)) !important; }
      }
      @media (max-width: 640px) {
        .categories-grid-all { grid-template-columns: repeat(2, minmax(0, 1fr)) !important; gap: 10px !important; }
      }
    ` : `
      @media (max-width: 900px) {
        .categories-grid {
          grid-template-columns: repeat(3, minmax(0, 1fr)) !important;
        }
      }
      @media (max-width: 640px) {
        .categories-grid {
          display: flex !important;
          flex-wrap: nowrap !important;
          overflow-x: auto !important;
          -webkit-overflow-scrolling: touch !important;
          scrollbar-width: none !important;
          padding-bottom: 4px !important;
          gap: 10px !important;
        }
        .categories-grid::-webkit-scrollbar { display: none; }
        .categories-grid > * {
          flex-shrink: 0 !important;
          width: 150px !important;
        }
      }
    `}</style>
    <div
      className={full ? "categories-grid-all" : "categories-grid"}
      style={{
        display: "grid",
        gridTemplateColumns: "repeat(4, minmax(0, 1fr))",
        gap: 12,
      }}
    >
      {show360 && cat360 && (
        <Link
          href={CATEGORY_360_HREF}
          className="cat-card cat-card-360"
          style={{
            display: "block",
            position: "relative",
            overflow: "hidden",
            padding: 16,
            minHeight: 90,
            background: "linear-gradient(135deg, var(--brand-light), var(--card-solid))",
            border: "1px solid var(--brand)",
            borderRadius: "var(--radius-lg)",
            boxShadow: "var(--shadow-xs)",
            textDecoration: "none",
            color: "inherit",
            transition: "box-shadow 0.2s, transform 0.2s",
          }}
        >
          <div style={{ position: "relative", zIndex: 1, fontWeight: 700, fontSize: 14, color: "var(--text)", lineHeight: 1.3, maxWidth: "65%" }}>
            {t("cat360.title")}
          </div>
          {cat360.count > 0 && (
            <div style={{ position: "relative", zIndex: 1, fontSize: 12, color: "var(--muted)", marginTop: 4 }}>
              {tp("search.count", cat360.count)}
            </div>
          )}
          {cat360.imageUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={cat360.imageUrl}
              alt={t("cat360.title")}
              style={{ position: "absolute", bottom: -6, right: -6, width: 72, height: 72, objectFit: "cover", borderRadius: 12, opacity: 0.95 }}
            />
          ) : (
            <div
              style={{
                position: "absolute", bottom: -4, right: -4, width: 64, height: 64, borderRadius: 12,
                background: "var(--brand)", color: "#fff", display: "flex", alignItems: "center",
                justifyContent: "center", fontWeight: 800, fontSize: 18,
              }}
            >
              360°
            </div>
          )}
        </Link>
      )}
      {categories.map((c) => (
        <Link
          key={c.id}
          href={`/search?category=${c.id}`}
          className="cat-card"
          style={{
            display: "block",
            position: "relative",
            overflow: "hidden",
            padding: "16px 16px 16px 16px",
            minHeight: 90,
            background: "var(--card-solid)",
            border: "1px solid var(--line-solid)",
            borderRadius: "var(--radius-lg)",
            boxShadow: "var(--shadow-xs)",
            textDecoration: "none",
            color: "inherit",
            transition: "box-shadow 0.2s, transform 0.2s",
          }}
        >
          <div
            style={{
              position: "relative",
              zIndex: 1,
              fontWeight: 700,
              fontSize: 14,
              color: "var(--text)",
              lineHeight: 1.3,
              maxWidth: "65%",
            }}
          >
            {categoryName(c, locale)}
          </div>

          {c.imageUrl ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img
              src={c.imageUrl}
              alt={categoryName(c, locale)}
              style={{
                position: "absolute",
                bottom: -6,
                right: -6,
                width: 72,
                height: 72,
                objectFit: "cover",
                borderRadius: 12,
                opacity: 0.95,
              }}
            />
          ) : (
            <div
              style={{
                position: "absolute",
                bottom: -4,
                right: -4,
                width: 64,
                height: 64,
                borderRadius: 12,
                background: "var(--brand-light)",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                opacity: 0.7,
              }}
            >
              <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="var(--brand)" strokeWidth="1.5">
                <rect x="3" y="3" width="7" height="7" />
                <rect x="14" y="3" width="7" height="7" />
                <rect x="14" y="14" width="7" height="7" />
                <rect x="3" y="14" width="7" height="7" />
              </svg>
            </div>
          )}
        </Link>
      ))}
    </div>
    </>
  );
}
