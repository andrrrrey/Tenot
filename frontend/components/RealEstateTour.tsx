"use client";

import dynamic from "next/dynamic";
import { useEffect, useState } from "react";
import { createPortal } from "react-dom";
import { getListingTour, type ListingTour, type TourPlan, type TourRoom } from "@/services/listings";
import { useT } from "@/i18n/I18nProvider";
import { tr } from "@/i18n/translate";

// Photo Sphere Viewer — отдельным чанком, только при открытии комнаты
const PanoramaCanvas = dynamic(() => import("./PanoramaCanvas"), {
  ssr: false,
  loading: () => <div className="pano360-overlay">{tr("pano.loadingViewer")}</div>,
});

/** План помещения с точками комнат. Используется и в просмотре, и в редакторе. */
export function TourPlanView({
  plan,
  rooms,
  activeId,
  onRoom,
  onPlanClick,
  crosshair,
}: {
  plan: TourPlan;
  rooms: TourRoom[];
  activeId?: number | null;
  onRoom?: (room: TourRoom) => void;
  onPlanClick?: (x: number, y: number) => void;
  crosshair?: boolean;
}) {
  return (
    <div
      className="tour-plan"
      style={{
        position: "relative", width: "100%", aspectRatio: `${plan.width} / ${plan.height}`, margin: "0 auto",
        // Высокие планы не растягиваем на всю страницу: не выше ~560 px
        maxWidth: `${Math.round((560 * plan.width) / plan.height)}px`,
        cursor: crosshair ? "crosshair" : undefined,
      }}
      onClick={(e) => {
        if (!onPlanClick) return;
        const r = e.currentTarget.getBoundingClientRect();
        onPlanClick(
          Math.min(1, Math.max(0, (e.clientX - r.left) / r.width)),
          Math.min(1, Math.max(0, (e.clientY - r.top) / r.height)),
        );
      }}
    >
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={plan.url} alt={plan.title ?? ""} style={{ width: "100%", height: "100%", objectFit: "contain", borderRadius: 10, background: "#fff" }} />
      {rooms
        .filter((r) => r.planId === plan.id && r.x !== null && r.y !== null)
        .map((r) => (
          <button
            key={r.id}
            type="button"
            className={`tour-dot${activeId === r.id ? " active" : ""}`}
            title={r.name}
            data-room={r.id}
            onClick={(e) => {
              e.stopPropagation();
              onRoom?.(r);
            }}
            style={{ left: `${r.x! * 100}%`, top: `${r.y! * 100}%` }}
          >
            <span>{r.name}</span>
          </button>
        ))}
    </div>
  );
}

/** Модальный просмотр панорам комнат с переходом между ними. */
function TourViewer({ rooms, startId, onClose }: { rooms: TourRoom[]; startId: number; onClose: () => void }) {
  const { t } = useT();
  const [idx, setIdx] = useState(Math.max(0, rooms.findIndex((r) => r.id === startId)));
  const room = rooms[idx];

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (e.key === "Escape") onClose();
      if (e.key === "ArrowRight") setIdx((i) => (i + 1) % rooms.length);
      if (e.key === "ArrowLeft") setIdx((i) => (i - 1 + rooms.length) % rooms.length);
    };
    window.addEventListener("keydown", onKey);
    document.body.style.overflow = "hidden";
    return () => {
      window.removeEventListener("keydown", onKey);
      document.body.style.overflow = "";
    };
  }, [onClose, rooms.length]);

  // Портал в body: предки страницы объявления (transform/overflow) не должны ограничивать fixed-окно
  return createPortal(
    <div className="tour-modal" role="dialog" aria-label={room.name}>
      <div className="tour-modal-bar">
        <strong>{room.name}</strong>
        <span className="muted" style={{ fontSize: 13 }}>{idx + 1} / {rooms.length}</span>
        <span style={{ flex: 1 }} />
        <button className="btn" onClick={onClose}>{t("tour.close")}</button>
      </div>
      <div className="tour-modal-body">
        <PanoramaCanvas key={room.id} src={room.panoramaUrl!} />
      </div>
      {rooms.length > 1 && (
        <div className="tour-modal-rooms">
          <button className="btn" onClick={() => setIdx((idx - 1 + rooms.length) % rooms.length)}>← {t("tour.prev")}</button>
          <div style={{ display: "flex", gap: 6, overflowX: "auto", flex: 1 }}>
            {rooms.map((r, i) => (
              <button key={r.id} className={i === idx ? "btn primary" : "btn"} style={{ whiteSpace: "nowrap" }} onClick={() => setIdx(i)}>
                {r.name}
              </button>
            ))}
          </div>
          <button className="btn" onClick={() => setIdx((idx + 1) % rooms.length)}>{t("tour.next")} →</button>
        </div>
      )}
    </div>,
    document.body,
  );
}

/** 360°-тур по недвижимости на странице объявления: план с точками или лента комнат. */
export function RealEstateTour({ listingId }: { listingId: number }) {
  const { t } = useT();
  const [tour, setTour] = useState<ListingTour | null>(null);
  const [planIdx, setPlanIdx] = useState(0);
  const [open, setOpen] = useState<number | null>(null);

  useEffect(() => {
    getListingTour(listingId).then(setTour).catch(() => setTour(null));
  }, [listingId]);

  const rooms = (tour?.rooms ?? []).filter((r) => r.status === "ready" && r.panoramaUrl);
  if (!tour || !rooms.length) return null;
  const plans = tour.plans.filter((p) => rooms.some((r) => r.planId === p.id && r.x !== null));
  const plan = plans[Math.min(planIdx, plans.length - 1)];

  return (
    <div className="tour-block">
      <div style={{ display: "flex", alignItems: "center", gap: 8, marginBottom: 10, flexWrap: "wrap" }}>
        <span className="badge-360" style={{ position: "static" }}>360°</span>
        <strong>{t("tour.title")}</strong>
        <span style={{ flex: 1 }} />
        {plans.length > 1 &&
          plans.map((p, i) => (
            <button key={p.id} className={i === planIdx ? "btn primary" : "btn"} style={{ padding: "4px 10px", fontSize: 13 }} onClick={() => setPlanIdx(i)}>
              {p.title || t("tour.planTab", { n: i + 1 })}
            </button>
          ))}
      </div>
      {plan && (
        <>
          <TourPlanView plan={plan} rooms={rooms} onRoom={(r) => setOpen(r.id)} />
          <div className="muted" style={{ fontSize: 12.5, margin: "6px 0 10px" }}>{t("tour.hint")}</div>
        </>
      )}
      <div className="tour-strip">
        {rooms.map((r) => (
          <button key={r.id} type="button" className="tour-thumb" onClick={() => setOpen(r.id)}>
            {/* eslint-disable-next-line @next/next/no-img-element */}
            {r.previewUrl && <img src={r.previewUrl} alt={r.name} loading="lazy" />}
            <span>{r.name}</span>
          </button>
        ))}
      </div>
      {open !== null && <TourViewer rooms={rooms} startId={open} onClose={() => setOpen(null)} />}
    </div>
  );
}
