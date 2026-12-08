"use client";

import dynamic from "next/dynamic";
import { useRef, useState } from "react";
import { getListing360, interiorGuide, type InteriorGuideStep } from "@/services/listings";
import { useT } from "@/i18n/I18nProvider";
import { tr } from "@/i18n/translate";

// Photo Sphere Viewer + three.js (~600 КБ) — отдельным чанком, только после нажатия.
const loadCanvas = () => import("./PanoramaCanvas");
const PanoramaCanvas = dynamic(loadCanvas, {
  ssr: false,
  loading: () => <div className="pano360-overlay">{tr("pano.loadingViewer")}</div>,
});

type Props = {
  listingId: number;
  previewUrl: string;
};

type Phase = "idle" | "loading" | "ready" | "error";

/**
 * Панорама салона 360°: превью → по нажатию полноценный просмотр (мышь, палец, гироскоп)
 * с экскурсией по салону в том же порядке, в каком его снимали в приложении.
 */
export function Panorama360({ listingId, previewUrl }: Props) {
  const [phase, setPhase] = useState<Phase>("idle");
  const { t } = useT();
  const [url, setUrl] = useState<string | null>(null);
  const [guide, setGuide] = useState<InteriorGuideStep[]>([]);
  const prefetched = useRef(false);

  // Намерение открыть (наведение / фокус / касание) — заранее подтягиваем чанк просмотрщика
  const prefetch = () => {
    if (prefetched.current) return;
    prefetched.current = true;
    loadCanvas().catch(() => {
      prefetched.current = false;
    });
  };

  const open = async () => {
    setPhase("loading");
    try {
      const { interior } = await getListing360(listingId);
      if (!interior?.url) throw new Error("no panorama");
      setUrl(interior.url);
      // Экскурсия в порядке съёмки: сиденье → приборы → КПП → лобовое → крыша → 360°
      setGuide(interiorGuide(interior));
      setPhase("ready");
    } catch {
      setPhase("error");
    }
  };

  return (
    <div className="pano360">
      {phase === "ready" && url ? (
        <PanoramaCanvas src={url} guide={guide} onError={() => setPhase("error")} />
      ) : (
        <>
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img
            src={previewUrl}
            alt={t("pano.interior")}
            className="pano360-preview"
            draggable={false}
            loading="lazy"
            decoding="async"
          />
          <span className="spin360-badge">{t("pano.interior")}</span>
          {phase === "idle" && (
            <button
              type="button"
              className="spin360-play"
              onClick={open}
              onPointerEnter={prefetch}
              onFocus={prefetch}
              onTouchStart={prefetch}
            >
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" aria-hidden>
                <circle cx="12" cy="12" r="9" />
                <ellipse cx="12" cy="12" rx="9" ry="3.5" />
              </svg>
              {t("pano.openInterior")}
            </button>
          )}
          {phase === "loading" && <div className="pano360-overlay">{t("pano.loading")}</div>}
          {phase === "error" && (
            <div className="pano360-overlay">
              <span>{t("pano.failed")}</span>
              <button type="button" className="btn" onClick={open}>
                {t("common.retry")}
              </button>
            </div>
          )}
        </>
      )}
    </div>
  );
}
