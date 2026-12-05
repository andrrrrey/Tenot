import Link from "next/link";
import { CategoriesGrid } from "@/components/CategoriesGrid";
import { FreshList } from "@/components/FreshList";
import { RecommendedList } from "@/components/RecommendedList";
import { HeroSlider } from "@/components/HeroSlider";
import { Hero360Slide } from "@/components/Hero360Slide";
import { getServerLocale } from "@/i18n/server";
import { translate } from "@/i18n/translate";
import type { MessageKey } from "@/i18n/messages";

export default async function HomePage() {
  const locale = await getServerLocale();
  const t = (key: MessageKey) => translate(locale, key);
  return (
    <div style={{ display: "flex", flexDirection: "column", gap: 32 }}>

      {/* Hero: слайдер с автопрокруткой */}
      <HeroSlider>
        <div className="grid" style={{ alignItems: "center", position: "relative" }}>
          <div className="hero-main" style={{ gridColumn: "span 7" }}>
            <div className="badge" style={{ marginBottom: 16 }}>
              {t("home.badge")}
            </div>
            <h1 className="h1">
              {t("home.titleA")}<br />
              <span style={{ color: "var(--brand)" }}>{t("home.titleFast")}</span> {t("home.titleB")}
            </h1>
            <p className="muted" style={{ marginTop: 14, marginBottom: 0, fontSize: 15, lineHeight: 1.7, maxWidth: 480 }}>
              {t("home.lead")}
            </p>
          </div>

          <div
            className="hero-how"
            style={{
              gridColumn: "span 5",
              background: "var(--soft-solid)",
              border: "1px solid var(--line-solid)",
              borderRadius: "var(--radius-lg)",
              padding: "24px 26px",
              boxShadow: "var(--shadow-sm)",
            }}
          >
            <div className="h2" style={{ marginBottom: 16 }}>{t("home.how")}</div>
            <div style={{ display: "flex", flexDirection: "column", gap: 16 }}>
              {[
                { num: "1", text: t("home.step1") },
                { num: "2", text: t("home.step2") },
                { num: "3", text: t("home.step3") },
              ].map((step) => (
                <div key={step.num} style={{ display: "flex", gap: 14, alignItems: "flex-start" }}>
                  <div
                    style={{
                      width: 32,
                      height: 32,
                      borderRadius: "50%",
                      background: "var(--brand)",
                      color: "#fff",
                      fontWeight: 700,
                      fontSize: 14,
                      display: "flex",
                      alignItems: "center",
                      justifyContent: "center",
                      flexShrink: 0,
                      boxShadow: "0 4px 12px var(--brand-glow)",
                    }}
                  >
                    {step.num}
                  </div>
                  <div style={{ fontSize: 14, lineHeight: 1.5, paddingTop: 6, color: "var(--muted)" }}>
                    {step.text}
                  </div>
                </div>
              ))}
            </div>
          </div>
        </div>

        <Hero360Slide locale={locale} />
      </HeroSlider>

      {/* Categories section */}
      <section>
        <div
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            marginBottom: 16,
          }}
        >
          <h2 className="h2">{t("home.categories")}</h2>
          {/* На мобильном категории — горизонтальная лента, поэтому даём переход ко всем */}
          <Link className="cats-all-link" href="/categories" style={{ color: "var(--brand)", fontWeight: 600, fontSize: 14 }}>
            {t("home.allCategories")}
          </Link>
          <style>{`
            .cats-all-link { display: none; }
            @media (max-width: 640px) { .cats-all-link { display: inline-flex; } }
          `}</style>
        </div>
        <CategoriesGrid />
      </section>

      {/* Fresh listings section */}
      <section>
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 16 }}>
          <h2 className="h2">{t("home.fresh")}</h2>
        </div>
        <FreshList />
        <div style={{ textAlign: "center", marginTop: 20 }}>
          <Link className="btn" href="/search" style={{ fontSize: 14, padding: "12px 28px" }}>
            {t("home.seeAll")}
          </Link>
        </div>
      </section>

      {/* Recommended section */}
      <RecommendedList />
    </div>
  );
}
