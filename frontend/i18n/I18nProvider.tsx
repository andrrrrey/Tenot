"use client";

import { createContext, useCallback, useContext, useMemo, useState } from "react";
import { LOCALE_COOKIE, Locale, setCurrentLocale } from "./config";
import type { MessageKey } from "./messages";
import { translate, translatePlural, type Vars } from "./translate";

export type TFunction = (key: MessageKey, vars?: Vars) => string;

type I18nContextValue = {
  locale: Locale;
  setLocale: (locale: Locale) => void;
  t: TFunction;
  /** Склонение по числу: ключи `<base>.one|few|many` (ru) и `<base>.one|other` (en). */
  tp: (base: string, count: number, vars?: Vars) => string;
};

const I18nContext = createContext<I18nContextValue | null>(null);

export function I18nProvider({ initialLocale, children }: { initialLocale: Locale; children: React.ReactNode }) {
  const [locale] = useState<Locale>(() => {
    setCurrentLocale(initialLocale);
    return initialLocale;
  });

  const setLocale = useCallback(
    (next: Locale) => {
      if (next === locale) return;
      setCurrentLocale(next);
      document.cookie = `${LOCALE_COOKIE}=${next}; path=/; max-age=${60 * 60 * 24 * 365}; samesite=lax`;
      // Сохраняем выбор в профиле (для писем/push); гостю ответит 401 — это нормально.
      fetch("/api/proxy/users/me", {
        method: "PATCH",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ locale: next }),
        keepalive: true,
      }).catch(() => {});
      // Полная перезагрузка: перерисуются и серверные части (<html lang>, метаданные),
      // и всё, что форматирует даты/числа вне React-контекста.
      window.location.reload();
    },
    [locale],
  );

  const value = useMemo<I18nContextValue>(
    () => ({
      locale,
      setLocale,
      t: (key, vars) => translate(locale, key, vars),
      tp: (base, count, vars) => translatePlural(locale, base, count, vars),
    }),
    [locale, setLocale],
  );

  return <I18nContext.Provider value={value}>{children}</I18nContext.Provider>;
}

export function useI18n(): I18nContextValue {
  const ctx = useContext(I18nContext);
  if (!ctx) throw new Error("useI18n must be used inside I18nProvider");
  return ctx;
}

/** Короткий хук: const { t } = useT(); */
export const useT = useI18n;
