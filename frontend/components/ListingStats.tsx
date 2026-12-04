"use client";

import type { Listing } from "@/services/listings";
import { getFavoritesCount } from "@/services/listings";
import { IconEye, IconHeart } from "@/components/Icons";
import { useT } from "@/i18n/I18nProvider";

type Props = {
  listing: Pick<Listing, "viewsCount" | "_count">;
  /** Overrides the favorites count from the listing (e.g. after a local toggle). */
  favoritesCount?: number;
  size?: number;
  style?: React.CSSProperties;
};

/** Views and favorites counters shown for every listing. */
export function ListingStats({ listing, favoritesCount, size = 12, style }: Props) {
  const favs = favoritesCount ?? getFavoritesCount(listing);
  const { t } = useT();
  return (
    <div
      style={{
        display: "flex",
        alignItems: "center",
        gap: 12,
        color: "var(--muted)",
        fontSize: size,
        fontWeight: 500,
        ...style,
      }}
    >
      <span title={t("card.views")} style={{ display: "inline-flex", alignItems: "center", gap: 4 }}>
        <IconEye size={size + 2} strokeWidth={1.8} />
        {listing.viewsCount ?? 0}
      </span>
      <span title={t("card.inFavorites")} style={{ display: "inline-flex", alignItems: "center", gap: 4 }}>
        <IconHeart size={size + 1} strokeWidth={1.8} />
        {favs}
      </span>
    </div>
  );
}
