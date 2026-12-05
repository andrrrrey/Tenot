"use client";

import { useT } from "@/i18n/I18nProvider";

/** Статус «Проверенный продавец» (п. 2.14) — выставляется администратором. */
export function VerifiedBadge({ verified, compact = false }: { verified?: boolean; compact?: boolean }) {
  const { t } = useT();
  if (!verified) return null;
  return (
    <span
      title={t("seller.verifiedHint")}
      style={{
        display: "inline-flex", alignItems: "center", gap: 4, padding: "2px 8px", borderRadius: 999,
        background: "rgba(22, 163, 74, 0.12)", color: "#15803d", fontSize: 11.5, fontWeight: 700, whiteSpace: "nowrap",
      }}
    >
      <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <polyline points="20 6 9 17 4 12" />
      </svg>
      {compact ? null : t("seller.verified")}
    </span>
  );
}
