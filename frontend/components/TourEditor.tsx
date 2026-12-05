"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { useT } from "@/i18n/I18nProvider";
import {
  createTourRoom,
  deleteTourPlan,
  deleteTourRoom,
  getListingTour,
  setTourRoomPanorama,
  updateTourPlan,
  updateTourRoom,
  uploadTourPlan,
  type ListingTour,
  type TourRoom,
} from "@/services/listings";
import { TourPlanView } from "./RealEstateTour";

const MAX_PANORAMA_BYTES = 25 * 1024 * 1024;

/**
 * Редактор 360°-тура (недвижимость) на странице редактирования объявления.
 * Изменения сохраняются сразу; склеиваемые в приложении комнаты опрашиваются до готовности.
 */
export function TourEditor({ listingId }: { listingId: number }) {
  const { t } = useT();
  const [tour, setTour] = useState<ListingTour | null>(null);
  const [planIdx, setPlanIdx] = useState(0);
  const [placing, setPlacing] = useState<number | null>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [roomName, setRoomName] = useState("");
  const [roomFile, setRoomFile] = useState<File | null>(null);
  const [planTitle, setPlanTitle] = useState("");
  const roomFileRef = useRef<HTMLInputElement>(null);

  const load = useCallback(() => getListingTour(listingId).then(setTour).catch((e) => setError(e.message)), [listingId]);
  useEffect(() => {
    load();
  }, [load]);

  // Склейка в приложении идёт на сервере — обновляем список, пока есть комнаты в работе
  const processing = tour?.rooms.some((r) => r.status === "processing");
  useEffect(() => {
    if (!processing) return;
    const timer = setInterval(load, 5000);
    return () => clearInterval(timer);
  }, [processing, load]);

  const run = async (fn: () => Promise<unknown>) => {
    setBusy(true);
    setError(null);
    try {
      await fn();
      await load();
    } catch (e: any) {
      setError(e.message || "Error");
    } finally {
      setBusy(false);
    }
  };

  const checkSize = (file: File) => {
    if (file.size > MAX_PANORAMA_BYTES) {
      setError(t("tour.edit.tooBig"));
      return false;
    }
    return true;
  };

  if (!tour) return <div className="muted">{error ?? t("common.loading")}</div>;

  const plan = tour.plans[Math.min(planIdx, tour.plans.length - 1)];

  const statusLabel = (r: TourRoom) =>
    r.status === "ready" ? t("tour.edit.ready")
      : r.status === "processing" ? t("tour.edit.processing")
      : r.status === "failed" ? `${t("tour.edit.failed")}: ${r.error ?? ""}`
      : t("tour.edit.noPanorama");

  return (
    <div id="tour-editor" style={{ display: "flex", flexDirection: "column", gap: 14 }}>
      <div className="muted" style={{ fontSize: 13 }}>{t("tour.edit.intro")}</div>
      {error && <div className="alert error">{error}</div>}

      {/* Планы */}
      <div style={{ display: "flex", gap: 8, flexWrap: "wrap", alignItems: "center" }}>
        {tour.plans.map((p, i) => (
          <button key={p.id} type="button" className={i === planIdx ? "btn primary" : "btn"} style={{ padding: "5px 12px", fontSize: 13 }}
            onClick={() => setPlanIdx(i)}>
            {p.title || t("tour.planTab", { n: i + 1 })}
          </button>
        ))}
        <input className="input" style={{ maxWidth: 260, padding: "7px 10px" }} placeholder={t("tour.edit.planTitle")}
          value={planTitle} onChange={(e) => setPlanTitle(e.target.value)} />
        <label className="btn" style={{ cursor: busy ? "default" : "pointer" }}>
          {busy ? t("tour.edit.uploading") : t("tour.edit.addPlan")}
          <input type="file" accept="image/jpeg,image/png,image/webp" hidden name="tour-plan" disabled={busy}
            onChange={(e) => {
              const f = e.target.files?.[0];
              e.target.value = "";
              if (f) run(async () => {
                await uploadTourPlan(listingId, f, planTitle.trim() || undefined);
                setPlanTitle("");
                setPlanIdx(tour.plans.length);
              });
            }} />
        </label>
      </div>

      {plan && (
        <div>
          <TourPlanView
            plan={plan}
            rooms={tour.rooms}
            activeId={placing}
            crosshair={placing !== null}
            onPlanClick={placing === null ? undefined : (x, y) => {
              const id = placing;
              setPlacing(null);
              run(() => updateTourRoom(listingId, id, { planId: plan.id, x, y }));
            }}
          />
          <div style={{ display: "flex", gap: 8, marginTop: 8, flexWrap: "wrap" }}>
            <input className="input" style={{ maxWidth: 260, padding: "6px 10px" }} defaultValue={plan.title ?? ""} key={plan.id}
              placeholder={t("tour.edit.planTitle")}
              onBlur={(e) => {
                const v = e.target.value.trim();
                if (v !== (plan.title ?? "")) run(() => updateTourPlan(listingId, plan.id, { title: v || null }));
              }} />
            <button type="button" className="btn" disabled={busy}
              onClick={() => confirm(t("tour.edit.deletePlanConfirm")) && run(async () => {
                await deleteTourPlan(listingId, plan.id);
                setPlanIdx(0);
              })}>
              {t("tour.edit.deletePlan")}
            </button>
          </div>
        </div>
      )}

      {/* Комнаты */}
      <div style={{ display: "flex", flexDirection: "column", gap: 8 }}>
        {tour.rooms.map((r) => (
          <div key={r.id} className="tour-room-row" style={{
            display: "flex", gap: 10, alignItems: "center", flexWrap: "wrap",
            border: "1px solid var(--line, #e5e7eb)", borderRadius: 10, padding: 8,
            background: placing === r.id ? "var(--brand-light)" : undefined,
          }}>
            {r.previewUrl
              // eslint-disable-next-line @next/next/no-img-element
              ? <img src={r.previewUrl} alt="" style={{ width: 96, aspectRatio: "2 / 1", objectFit: "cover", borderRadius: 6 }} />
              : <div style={{ width: 96, aspectRatio: "2 / 1", borderRadius: 6, background: "var(--soft, #f3f4f6)" }} />}
            <div style={{ flex: "1 1 180px", minWidth: 0 }}>
              <input className="input" style={{ padding: "6px 10px" }} defaultValue={r.name} aria-label={t("tour.edit.roomName")}
                onBlur={(e) => {
                  const v = e.target.value.trim();
                  if (v && v !== r.name) run(() => updateTourRoom(listingId, r.id, { name: v }));
                }} />
              <div className="muted" style={{ fontSize: 12, marginTop: 3 }}>
                {statusLabel(r)}
                {r.planId !== null && r.x !== null && ` · ${t("tour.edit.onPlan")}`}
              </div>
            </div>
            <label className="btn" style={{ padding: "5px 10px", fontSize: 13, cursor: "pointer" }}>
              {r.panoramaUrl ? t("tour.edit.replacePanorama") : t("tour.edit.uploadPanorama")}
              <input type="file" accept="image/jpeg,image/png,image/webp" hidden disabled={busy || r.status === "processing"}
                onChange={(e) => {
                  const f = e.target.files?.[0];
                  e.target.value = "";
                  if (f && checkSize(f)) run(() => setTourRoomPanorama(listingId, r.id, f));
                }} />
            </label>
            {plan && (
              <button type="button" className="btn" style={{ padding: "5px 10px", fontSize: 13 }} disabled={busy}
                onClick={() => setPlacing(placing === r.id ? null : r.id)}>
                {placing === r.id ? t("tour.edit.placing") : t("tour.edit.place")}
              </button>
            )}
            {r.planId !== null && (
              <button type="button" className="btn" style={{ padding: "5px 10px", fontSize: 13 }} disabled={busy}
                onClick={() => run(() => updateTourRoom(listingId, r.id, { planId: null }))}>
                {t("tour.edit.unplace")}
              </button>
            )}
            <button type="button" className="btn" style={{ padding: "5px 10px", fontSize: 13 }} disabled={busy}
              onClick={() => confirm(t("tour.edit.deleteRoomConfirm", { name: r.name })) && run(() => deleteTourRoom(listingId, r.id))}>
              {t("tour.edit.deleteRoom")}
            </button>
          </div>
        ))}
      </div>

      {/* Новая комната */}
      <div style={{ display: "flex", gap: 8, flexWrap: "wrap", alignItems: "center" }}>
        <input className="input" name="tour-room-name" style={{ flex: "1 1 200px", padding: "8px 10px" }} placeholder={t("tour.edit.roomName")}
          value={roomName} onChange={(e) => setRoomName(e.target.value)} maxLength={60} />
        <label className="btn" style={{ cursor: "pointer", maxWidth: 260, overflow: "hidden", textOverflow: "ellipsis", whiteSpace: "nowrap" }}>
          {roomFile ? roomFile.name : t("tour.edit.panoramaFile")}
          <input ref={roomFileRef} type="file" name="tour-room-panorama" accept="image/jpeg,image/png,image/webp" hidden
            onChange={(e) => {
              const f = e.target.files?.[0] ?? null;
              setRoomFile(f && checkSize(f) ? f : null);
            }} />
        </label>
        <button type="button" className="btn primary" disabled={busy || !roomName.trim()}
          onClick={() => run(async () => {
            await createTourRoom(listingId, roomName.trim(), roomFile);
            setRoomName("");
            setRoomFile(null);
            if (roomFileRef.current) roomFileRef.current.value = "";
          })}>
          {busy ? t("tour.edit.uploading") : t("tour.edit.addRoom")}
        </button>
      </div>
    </div>
  );
}
