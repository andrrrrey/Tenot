export const LOCALES = ["ru", "en"] as const;
export type Locale = (typeof LOCALES)[number];
export const DEFAULT_LOCALE: Locale = "ru";
/** Cookie с выбранным языком: читается сервером (layout) и клиентом. */
export const LOCALE_COOKIE = "lang";

export function isLocale(value: unknown): value is Locale {
  return value === "ru" || value === "en";
}

/** BCP-47 тег для Intl.* */
export function intlTag(locale: Locale): string {
  return locale === "en" ? "en-US" : "ru-RU";
}

let current: Locale = DEFAULT_LOCALE;

/** Текущий язык для кода вне React (форматтеры, api-клиент). Обновляет I18nProvider. */
export function getCurrentLocale(): Locale {
  return current;
}

export function setCurrentLocale(locale: Locale) {
  current = locale;
}
