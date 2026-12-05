"use client";

import { useEffect, useRef } from "react";
import { Viewer } from "@photo-sphere-viewer/core";
import { GyroscopePlugin } from "@photo-sphere-viewer/gyroscope-plugin";
import "@photo-sphere-viewer/core/index.css";
import { tr } from "@/i18n/translate";

type Props = {
  src: string;
  onError?: () => void;
};

/**
 * Сам просмотрщик сферической панорамы (Photo Sphere Viewer, MIT).
 * Подключается только через next/dynamic из Panorama360 — в основной бандл не попадает.
 */
export default function PanoramaCanvas({ src, onError }: Props) {
  const ref = useRef<HTMLDivElement>(null);
  // Колбэк — через ref, чтобы новый onError при перерисовке родителя не пересоздавал просмотрщик.
  const onErrorRef = useRef(onError);
  onErrorRef.current = onError;

  useEffect(() => {
    if (!ref.current) return;
    const viewer = new Viewer({
      container: ref.current,
      panorama: src,
      defaultZoomLvl: 30,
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
    viewer.addEventListener("panorama-error", () => onErrorRef.current?.());
    return () => viewer.destroy();
  }, [src]);

  return <div ref={ref} className="pano360-canvas" />;
}
