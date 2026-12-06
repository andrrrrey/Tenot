"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import { setCaptchaHandler, type CaptchaChallenge } from "@/lib/api";
import { useT } from "@/i18n/I18nProvider";

declare global {
  interface Window {
    smartCaptcha?: {
      render: (el: HTMLElement, opts: { sitekey: string; hl?: string; callback?: (token: string) => void }) => number;
      destroy?: (id?: number) => void;
    };
  }
}

const SCRIPT_SRC = "https://smartcaptcha.yandexcloud.net/captcha.js";
let scriptPromise: Promise<void> | null = null;

function loadSmartCaptcha(): Promise<void> {
  if (window.smartCaptcha) return Promise.resolve();
  if (!scriptPromise) {
    scriptPromise = new Promise<void>((resolve, reject) => {
      const s = document.createElement("script");
      s.src = SCRIPT_SRC;
      s.async = true;
      s.onload = () => (window.smartCaptcha ? resolve() : reject(new Error("smartCaptcha missing")));
      s.onerror = () => reject(new Error("captcha script failed"));
      document.head.appendChild(s);
    }).catch((e) => {
      scriptPromise = null;
      throw e;
    });
  }
  return scriptPromise;
}

async function verifyToken(token: string) {
  const res = await fetch("/api/proxy/captcha/verify", {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ token }),
    cache: "no-store",
  });
  return res.ok;
}

type Pending = { challenge: CaptchaChallenge; promise: Promise<boolean>; resolve: (ok: boolean) => void };

/**
 * Анти-парсинг (п. 2.15): окно Yandex SmartCaptcha. Вызывается автоматически из lib/api,
 * когда API отвечает 429 CAPTCHA_REQUIRED (слишком много просмотров карточек с IP).
 * Несколько одновременных запросов ждут одну и ту же капчу.
 */
export function CaptchaProvider() {
  const { t, locale } = useT();
  const [pending, setPending] = useState<Pending | null>(null);
  const pendingRef = useRef<Pending | null>(null);
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const boxRef = useRef<HTMLDivElement>(null);

  const finish = useCallback((ok: boolean) => {
    const p = pendingRef.current;
    pendingRef.current = null;
    setPending(null);
    setError(null);
    setBusy(false);
    p?.resolve(ok);
  }, []);

  useEffect(() => {
    setCaptchaHandler((challenge) => {
      if (pendingRef.current) return pendingRef.current.promise;
      let resolve!: (ok: boolean) => void;
      const promise = new Promise<boolean>((r) => (resolve = r));
      const p = { challenge, promise, resolve };
      pendingRef.current = p;
      setPending(p);
      return promise;
    });
    return () => setCaptchaHandler(null);
  }, []);

  const submitToken = useCallback(
    async (token: string) => {
      setBusy(true);
      setError(null);
      try {
        if (await verifyToken(token)) return finish(true);
      } catch {
        // сеть
      }
      setBusy(false);
      setError(t("captcha.failed"));
    },
    [finish, t]
  );

  // Виджет SmartCaptcha («Я не робот»)
  useEffect(() => {
    if (!pending || pending.challenge.provider !== "yandex" || !pending.challenge.siteKey) return;
    let widgetId: number | undefined;
    let cancelled = false;
    loadSmartCaptcha()
      .then(() => {
        if (cancelled || !boxRef.current || !window.smartCaptcha) return;
        boxRef.current.innerHTML = "";
        widgetId = window.smartCaptcha.render(boxRef.current, {
          sitekey: pending.challenge.siteKey,
          hl: locale,
          callback: (token) => void submitToken(token),
        });
      })
      .catch(() => !cancelled && setError(t("captcha.loadError")));
    return () => {
      cancelled = true;
      if (widgetId !== undefined) window.smartCaptcha?.destroy?.(widgetId);
    };
  }, [pending, locale, submitToken, t]);

  if (!pending) return null;

  return (
    <div
      role="dialog"
      aria-modal="true"
      aria-labelledby="captcha-title"
      style={{
        position: "fixed", inset: 0, zIndex: 2000, background: "rgba(15, 23, 42, 0.55)",
        display: "flex", alignItems: "center", justifyContent: "center", padding: 16,
      }}
    >
      <div className="card" style={{ maxWidth: 420, width: "100%", padding: 24 }}>
        <h2 id="captcha-title" style={{ fontSize: 18, fontWeight: 700, margin: "0 0 8px" }}>{t("captcha.title")}</h2>
        <p className="muted" style={{ fontSize: 14, margin: "0 0 16px" }}>{t("captcha.text")}</p>
        {pending.challenge.provider === "fake" ? (
          <button className="btn primary" disabled={busy} onClick={() => void submitToken("fake")}>
            {t("captcha.fakeButton")}
          </button>
        ) : (
          <div ref={boxRef} style={{ minHeight: 100 }} />
        )}
        {error && <div className="alert error" style={{ marginTop: 12 }}>{error}</div>}
        <div style={{ marginTop: 16, textAlign: "right" }}>
          <button className="btn" onClick={() => finish(false)}>{t("captcha.cancel")}</button>
        </div>
      </div>
    </div>
  );
}
