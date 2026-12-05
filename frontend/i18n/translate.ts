import { Locale, getCurrentLocale, intlTag } from "./config";
import { MessageKey, messages } from "./messages";

export type Vars = Record<string, string | number>;

function interpolate(text: string, vars?: Vars) {
  if (!vars) return text;
  return text.replace(/\{(\w+)\}/g, (m, name) => (name in vars ? String(vars[name]) : m));
}

export function translate(locale: Locale, key: MessageKey, vars?: Vars): string {
  const dict = messages[locale] as Record<string, string>;
  const text = dict[key] ?? (messages.ru as Record<string, string>)[key] ?? key;
  return interpolate(text, vars);
}

export function translatePlural(locale: Locale, base: string, count: number, vars?: Vars): string {
  const dict = messages[locale] as Record<string, string>;
  const category = new Intl.PluralRules(intlTag(locale)).select(count);
  const text =
    dict[`${base}.${category}`] ?? dict[`${base}.other`] ?? dict[`${base}.many`] ?? dict[`${base}.one`] ?? base;
  return interpolate(text, { count, ...vars });
}


/** Перевод вне React-компонентов (сервисы, обработчики) — по текущему языку страницы. */
export function tr(key: MessageKey, vars?: Vars): string {
  return translate(getCurrentLocale(), key, vars);
}
