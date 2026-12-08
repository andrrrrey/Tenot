"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { Viewer } from "@photo-sphere-viewer/core";
import { GyroscopePlugin } from "@photo-sphere-viewer/gyroscope-plugin";
import "@photo-sphere-viewer/core/index.css";
import { tr } from "@/i18n/translate";
import { useT } from "@/i18n/I18nProvider";
import type { InteriorGuideStep, InteriorStep } from "@/services/listings";

type Props = {
  src: string;
  onError?: () => void;
  /**
   * Шаги экскурсии по салону (сиденье → приборы → КПП → лобовое → крыша → 360°).
   * Есть — панорама открывается на первом шаге и сама проходит их по порядку.
   */
  guide?: InteriorGuideStep[];
};

const STEP_ANIM_MS = 1200;
const STEP_PAUSE_MS = 1600;
/** Скорость кругового обзора на последнем шаге, рад/с. */
const SPIN_RAD_PER_S = 0.35;

const deg = (v: number) => `${v}deg`;

const STEP_KEYS = {
  driverSeat: "pano.step.driverSeat",
  dashboard: "pano.step.dashboard",
  gearbox: "pano.step.gearbox",
  windshield: "pano.step.windshield",
  roof: "pano.step.roof",
  around: "pano.step.around",
} as const satisfies Record<InteriorStep, string>;

/**
 * Сам просмотрщик сферической панорамы (Photo Sphere Viewer, MIT).
 * Подключается только через next/dynamic из Panorama360 — в основной бандл не попадает.
 */
export default function PanoramaCanvas({ src, onError, guide }: Props) {
  const ref = useRef<HTMLDivElement>(null);
  const { t } = useT();
  // Колбэк — через ref, чтобы новый onError при перерисовке родителя не пересоздавал просмотрщик.
  const onErrorRef = useRef(onError);
  onErrorRef.current = onError;
  const guideRef = useRef(guide);
  guideRef.current = guide;

  const viewerRef = useRef<Viewer | null>(null);
  const tourToken = useRef(0); // смена номера отменяет идущую экскурсию
  const spinFrame = useRef<number | null>(null);
  const [active, setActive] = useState<number | null>(guide?.length ? 0 : null);
  const [touring, setTouring] = useState(false);

  const stopSpin = () => {
    if (spinFrame.current !== null) cancelAnimationFrame(spinFrame.current);
    spinFrame.current = null;
  };

  /** Медленное вращение по кругу — последний шаг «Салон 360°». */
  const startSpin = useCallback(() => {
    stopSpin();
    let last = performance.now();
    const tick = (now: number) => {
      const viewer = viewerRef.current;
      if (!viewer) return;
      const dt = (now - last) / 1000;
      last = now;
      const pos = viewer.getPosition();
      viewer.rotate({ yaw: pos.yaw + SPIN_RAD_PER_S * dt, pitch: pos.pitch });
      spinFrame.current = requestAnimationFrame(tick);
    };
    spinFrame.current = requestAnimationFrame(tick);
  }, []);

  /** Повернуть камеру к шагу [i]. Возвращает false, если поворот прервали. */
  const goStep = useCallback(
    async (i: number) => {
      const viewer = viewerRef.current;
      const step = guideRef.current?.[i];
      if (!viewer || !step) return false;
      stopSpin();
      setActive(i);
      await viewer.stopAnimation();
      const done = await viewer.animate({ yaw: deg(step.yaw), pitch: deg(step.pitch), speed: STEP_ANIM_MS });
      if (done && step.step === "around") startSpin();
      return !!done;
    },
    [startSpin],
  );

  const stopTour = useCallback(() => {
    tourToken.current++;
    stopSpin();
    viewerRef.current?.stopAnimation();
    setTouring(false);
  }, []);

  const startTour = useCallback(async () => {
    const steps = guideRef.current;
    if (!steps?.length) return;
    const token = ++tourToken.current;
    setTouring(true);
    for (let i = 0; i < steps.length; i++) {
      if (token !== tourToken.current) return;
      const ok = await goStep(i);
      if (!ok || token !== tourToken.current) return;
      if (i < steps.length - 1) await new Promise((r) => setTimeout(r, STEP_PAUSE_MS));
    }
    // Последний шаг продолжает вращаться, пока пользователь не возьмёт управление.
    if (token === tourToken.current) setTouring(false);
  }, [goStep]);

  useEffect(() => {
    if (!ref.current) return;
    const first = guideRef.current?.[0];
    const viewer = new Viewer({
      container: ref.current,
      panorama: src,
      defaultZoomLvl: 30,
      // Салон открывается на водительском сиденье — первом шаге съёмки.
      ...(first ? { defaultYaw: deg(first.yaw), defaultPitch: deg(first.pitch) } : {}),
      // Колесо мыши прокручивает страницу; масштаб — кнопками или Ctrl + колесо
      mousewheel: true,
      mousewheelCtrlKey: true,
      touchmoveTwoFingers: false,
      // Кнопка гироскопа показывается только на устройствах с датчиками;
      // на iOS разрешение запрашивается по нажатию на неё.
      plugins: [[GyroscopePlugin, { touchmove: true }]],
      navbar: ["zoom", "gyroscope", "fullscreen"],
      lang: {
        zoom: tr("pano.zoom"),
        zoomOut: tr("pano.zoomOut"),
        zoomIn: tr("pano.zoomIn"),
        fullscreen: tr("pano.fullscreen"),
        gyroscope: tr("pano.gyroscope"),
        loadError: tr("pano.failed"),
        ctrlZoom: tr("pano.ctrlZoom"),
      },
      loadingTxt: tr("common.loading"),
    });
    viewerRef.current = viewer;
    viewer.addEventListener("panorama-error", () => onErrorRef.current?.());
    if (first) viewer.addEventListener("ready", () => void startTour(), { once: true });

    // Любое касание, колесо или клавиша — пользователь смотрит сам, экскурсию останавливаем.
    const el = ref.current;
    const interrupt = () => {
      if (guideRef.current?.length) stopTour();
    };
    el.addEventListener("pointerdown", interrupt, true);
    el.addEventListener("wheel", interrupt, { capture: true, passive: true });
    el.addEventListener("keydown", interrupt, true);
    return () => {
      el.removeEventListener("pointerdown", interrupt, true);
      el.removeEventListener("wheel", interrupt, true);
      el.removeEventListener("keydown", interrupt, true);
      // Счётчик меняется намеренно: отменяет экскурсию, запущенную этим просмотрщиком.
      // eslint-disable-next-line react-hooks/exhaustive-deps
      tourToken.current++;
      stopSpin();
      viewerRef.current = null;
      viewer.destroy();
    };
  }, [src, startTour, stopTour]);

  return (
    <>
      <div ref={ref} className="pano360-canvas" />
      {guide && guide.length > 0 && (
        <div className="pano-guide">
          <button
            type="button"
            className="pano-guide-tour"
            onClick={() => (touring ? stopTour() : void startTour())}
          >
            {touring ? `■ ${t("pano.tourStop")}` : `▶ ${t("pano.tour")}`}
          </button>
          <div className="pano-guide-steps" role="tablist" aria-label={t("pano.tour")}>
            {guide.map((g, i) => (
              <button
                key={g.step}
                type="button"
                role="tab"
                aria-selected={i === active}
                className={`pano-guide-step${i === active ? " active" : ""}`}
                onClick={() => {
                  stopTour();
                  void goStep(i);
                }}
              >
                <span className="pano-guide-num">{i + 1}</span>
                {t(STEP_KEYS[g.step])}
              </button>
            ))}
          </div>
        </div>
      )}
    </>
  );
}
