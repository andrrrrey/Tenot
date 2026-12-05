"use client";

import { useEffect, useState } from "react";
import Link from "next/link";
import { useRequireRole } from "@/hooks/useRequireRole";
import { getMyListings, toggleListing, deleteListing, getCoverUrl, type Listing } from "@/services/listings";
import { ListingStats } from "@/components/ListingStats";
import { useT } from "@/i18n/I18nProvider";
import { formatPrice, formatTime } from "@/lib/format";

export default function MyItemsPage() {
  const { user, loading: authLoading } = useRequireRole(["USER", "ADMIN"]);
  const [listings, setListings] = useState<Listing[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const { t, locale } = useT();

  useEffect(() => {
    if (!user) return;

    setLoading(true);
    getMyListings()
      .then((data) => {
        setListings(
          data.sort(
            (a, b) =>
              new Date(b.createdAt).getTime() - new Date(a.createdAt).getTime()
          )
        );
      })
      .catch((e) => {
        setError(e.message || t("items.loadError"));
      })
      .finally(() => setLoading(false));
  }, [user]);

  const handleToggle = async (id: number, currentActive: boolean) => {
    if (!confirm(currentActive ? t("items.confirmHide") : t("items.confirmShow"))) return;

    try {
      const updated = await toggleListing(id, !currentActive);
      setListings((prev) =>
        prev.map((l) => (l.id === id ? { ...l, isActive: updated.isActive } : l))
      );
    } catch (e: any) {
      alert(e.message || t("items.statusError"));
    }
  };

  const handleDelete = async (id: number) => {
    if (!confirm(t("items.confirmDelete"))) return;

    try {
      await deleteListing(id);
      setListings((prev) => prev.filter((l) => l.id !== id));
    } catch (e: any) {
      alert(e.message || t("items.deleteError"));
    }
  };

  if (authLoading) {
    return <div className="card">{t("common.loading")}</div>;
  }

  return (
    <div>
      <div className="row" style={{ justifyContent: "space-between", flexWrap: "wrap" }}>
        <h1 className="h2">{t("me.myListings")}</h1>
        <Link className="btn primary" href="/add">
          {t("header.post")}
        </Link>
      </div>

      {error && (
        <div className="card" style={{ marginTop: 12, color: "red" }}>
          {error}
        </div>
      )}

      <div className="my-items-grid" style={{ marginTop: 12 }}>
        {loading ? (
          <div className="card" style={{ gridColumn: "1 / -1" }}>
            {t("items.loading")}
          </div>
        ) : (
          <>
            {listings.map((listing) => {
              const coverUrl = getCoverUrl(listing.images);
              return (
              <div
                key={listing.id}
                className="card"
                style={{
                  opacity: listing.isActive ? 1 : 0.6,
                  position: "relative",
                }}
              >
                <Link
                  href={`/listing/${listing.id}`}
                  style={{ textDecoration: "none", color: "inherit" }}
                >
                  {coverUrl && (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img
                      src={coverUrl}
                      alt={listing.title}
                      style={{
                        width: "100%",
                        height: 120,
                        objectFit: "cover",
                        borderRadius: 8,
                        marginBottom: 8,
                      }}
                    />
                  )}
                  <div className="h3" style={{ margin: 0 }}>
                    {listing.title}
                  </div>
                  <div style={{ marginTop: 8, fontWeight: 800 }}>
                    {formatPrice(listing.price, locale)}
                  </div>
                  <div className="muted" style={{ marginTop: 4, fontSize: 12 }}>
                    {formatTime(listing.createdAt, locale)}
                  </div>
                  <ListingStats listing={listing} style={{ marginTop: 6 }} />
                </Link>

                {!listing.isActive && (
                  <div
                    style={{
                      position: "absolute",
                      top: 10,
                      left: 10,
                      background: "#f59e0b",
                      color: "#fff",
                      padding: "2px 8px",
                      borderRadius: 4,
                      fontSize: 12,
                    }}
                  >
                    {t("items.hidden")}
                  </div>
                )}

                <div style={{ display: "flex", gap: 8, marginTop: 10, flexWrap: "wrap" }}>
                  <Link
                    className="btn"
                    href={`/edit/${listing.id}`}
                    style={{ flex: "1 1 100%", textAlign: "center", textDecoration: "none" }}
                  >
                    {t("common.edit")}
                  </Link>
                  <button
                    className="btn"
                    style={{ flex: 1 }}
                    onClick={() => handleToggle(listing.id, listing.isActive)}
                  >
                    {listing.isActive ? t("items.hide") : t("items.show")}
                  </button>
                  <button
                    className="btn"
                    style={{
                      flex: 1,
                      color: "#dc2626",
                      borderColor: "#fecaca",
                    }}
                    onClick={() => handleDelete(listing.id)}
                  >
                    {t("common.delete")}
                  </button>
                </div>
              </div>
              );
            })}

            {listings.length === 0 && (
              <div className="card" style={{ gridColumn: "1 / -1" }}>
                {t("items.empty")}{" "}
                <Link href="/add" style={{ color: "var(--brand)", fontWeight: 700 }}>
                  {t("header.post")}
                </Link>
              </div>
            )}
          </>
        )}
      </div>

      <style>{`
        .my-items-grid {
          display: grid;
          grid-template-columns: repeat(3, 1fr);
          gap: 16px;
          align-items: start;
        }
        @media (max-width: 900px) {
          .my-items-grid {
            grid-template-columns: repeat(2, 1fr);
          }
        }
        @media (max-width: 640px) {
          .my-items-grid {
            grid-template-columns: repeat(2, minmax(0, 1fr));
            gap: 10px;
          }
        }
        @media (max-width: 360px) {
          .my-items-grid {
            grid-template-columns: 1fr;
          }
        }
      `}</style>
    </div>
  );
}
