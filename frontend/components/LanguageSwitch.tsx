"use client";

import { LOCALES } from "@/i18n/config";
import { useT } from "@/i18n/I18nProvider";

/** Переключатель языка интерфейса RU | EN. */
export function LanguageSwitch({ compact = false }: { compact?: boolean }) {
  const { locale, setLocale, t } = useT();
  return (
    <div className="lang-switch" role="group" aria-label={t("lang.switch")} data-compact={compact || undefined}>
      {LOCALES.map((code) => (
        <button
          key={code}
          type="button"
          className={code === locale ? "active" : undefined}
          aria-pressed={code === locale}
          onClick={() => setLocale(code)}
          title={code === "ru" ? "Русский" : "English"}
        >
          {code.toUpperCase()}
        </button>
      ))}
      <style>{`
        .lang-switch {
          display: inline-flex;
          flex-shrink: 0;
          border: 1px solid var(--line-solid, #e5e7eb);
          border-radius: 10px;
          overflow: hidden;
          background: var(--card, #fff);
          height: 32px;
        }
        .lang-switch button {
          border: none;
          background: transparent;
          padding: 0 9px;
          font: inherit;
          font-size: 12px;
          font-weight: 700;
          color: var(--muted, #6b7280);
          cursor: pointer;
        }
        .lang-switch button.active {
          background: var(--brand);
          color: #fff;
        }
        .lang-switch[data-compact] { height: 28px; }
        .lang-switch[data-compact] button { padding: 0 7px; font-size: 11px; }
      `}</style>
    </div>
  );
}
