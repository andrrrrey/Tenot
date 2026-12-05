import { Locale, getCurrentLocale, intlTag } from "@/i18n/config";

type DateInput = string | number | Date;

function toDate(value: DateInput): Date {
  return value instanceof Date ? value : new Date(typeof value === "number" ? value : Date.parse(value));
}

/** Число с разделителями групп по языку: «1 000» / «1,000». */
export function formatNumber(value: number, locale: Locale = getCurrentLocale()): string {
  return new Intl.NumberFormat(intlTag(locale), { maximumFractionDigits: 2 }).format(value);
}

/** Цена всегда в рублях — в обеих языковых версиях: «1 000 ₽» / «1,000 ₽». */
export function formatPrice(value: number, locale: Locale = getCurrentLocale()): string {
  const amount = new Intl.NumberFormat(intlTag(locale), { maximumFractionDigits: 0 }).format(value);
  return `${amount} ₽`;
}

export function formatDate(
  value: DateInput,
  options: Intl.DateTimeFormatOptions = { day: "numeric", month: "long", year: "numeric" },
  locale: Locale = getCurrentLocale(),
): string {
  return toDate(value).toLocaleDateString(intlTag(locale), options);
}

export function formatTime(value: DateInput, locale: Locale = getCurrentLocale()): string {
  return toDate(value).toLocaleString(intlTag(locale), {
    day: "2-digit",
    month: "2-digit",
    year: "numeric",
    hour: "2-digit",
    minute: "2-digit",
  });
}

/** Для карточек/списков */
export function formatTimeShort(value: DateInput, locale: Locale = getCurrentLocale()): string {
  return toDate(value).toLocaleDateString(intlTag(locale), { day: "2-digit", month: "2-digit" });
}

export function formatClock(value: DateInput, locale: Locale = getCurrentLocale()): string {
  return toDate(value).toLocaleTimeString(intlTag(locale), { hour: "2-digit", minute: "2-digit" });
}

/** Ключ календарного дня в локальном времени — для группировки сообщений. */
export function dayKey(value: DateInput): string {
  const d = toDate(value);
  return `${d.getFullYear()}-${d.getMonth()}-${d.getDate()}`;
}

/** Заголовок дня в чате: «Сегодня», «Вчера», «18 ноября», «18 ноября 2025». */
export function formatChatDay(value: DateInput, locale: Locale = getCurrentLocale()): string {
  const d = toDate(value);
  const now = new Date();
  const yesterday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - 1);
  if (dayKey(d) === dayKey(now)) return locale === "en" ? "Today" : "Сегодня";
  if (dayKey(d) === dayKey(yesterday)) return locale === "en" ? "Yesterday" : "Вчера";
  return d.toLocaleDateString(intlTag(locale), {
    day: "numeric",
    month: "long",
    ...(d.getFullYear() === now.getFullYear() ? {} : { year: "numeric" }),
  });
}

/** Номер +7XXXXXXXXXX → «+7 (XXX) XXX-XX-XX»; прочее — как есть. */
export function formatPhone(value: string | null | undefined): string {
  if (!value) return "";
  const digits = value.replace(/\D/g, "");
  if (digits.length !== 11 || !/^[78]/.test(digits)) return value;
  const d = digits.slice(1);
  return `+7 (${d.slice(0, 3)}) ${d.slice(3, 6)}-${d.slice(6, 8)}-${d.slice(8, 10)}`;
}

/* ── Локализованные данные бэкенда (категории и характеристики) ─────────── */

type NamedCategory = { name: string; nameEn?: string | null };

export function categoryName(cat: NamedCategory | null | undefined, locale: Locale = getCurrentLocale()): string {
  if (!cat) return "";
  return locale === "en" && cat.nameEn ? cat.nameEn : cat.name;
}

type LabeledField = { label: string; labelEn?: string | null; options?: unknown; optionsEn?: unknown };

export function fieldLabel(field: LabeledField, locale: Locale = getCurrentLocale()): string {
  return locale === "en" && field.labelEn ? field.labelEn : field.label;
}

/** Подпись варианта SELECT/MULTISELECT: значение в БД русское, EN берём по индексу из optionsEn. */
export function optionLabel(field: LabeledField, value: string, locale: Locale = getCurrentLocale()): string {
  if (locale !== "en" || !Array.isArray(field.options) || !Array.isArray(field.optionsEn)) return value;
  const index = (field.options as string[]).indexOf(value);
  const en = index >= 0 ? (field.optionsEn as string[])[index] : undefined;
  return en || value;
}
