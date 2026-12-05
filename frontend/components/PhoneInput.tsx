"use client";

import { forwardRef, useRef } from "react";

/** Только российские номера: код +7 и ровно 10 цифр после него. */
export const RU_PHONE_DIGITS = 10;

/** 10 цифр номера без кода страны из любой записи (+7…, 8…, с пробелами и скобками). */
export function nationalDigits(value: string | null | undefined): string {
  const raw = String(value ?? "").trim();
  let digits: string;
  if (raw.startsWith("+7")) {
    digits = raw.slice(2).replace(/\D/g, "");
  } else {
    digits = raw.replace(/\D/g, "");
    if (digits.length > RU_PHONE_DIGITS && /^[78]/.test(digits)) digits = digits.slice(1);
  }
  return digits.slice(0, RU_PHONE_DIGITS);
}

/** «9001234567» → «+7 (900) 123-45-67», по мере ввода. */
export function maskRuPhone(national: string): string {
  if (!national) return "";
  const d = national;
  let out = "+7 (" + d.slice(0, 3);
  if (d.length >= 3) out += ")";
  if (d.length > 3) out += " " + d.slice(3, 6);
  if (d.length > 6) out += "-" + d.slice(6, 8);
  if (d.length > 8) out += "-" + d.slice(8, 10);
  return out;
}

/** Каноничная запись для API: +7XXXXXXXXXX (или пусто). */
export function toCanonicalPhone(national: string): string {
  return national ? `+7${national}` : "";
}

export function isCompleteRuPhone(value: string | null | undefined): boolean {
  return /^\+7\d{10}$/.test(String(value ?? ""));
}

type Props = Omit<React.InputHTMLAttributes<HTMLInputElement>, "value" | "onChange" | "type"> & {
  value: string;
  /** Отдаёт номер в виде +7XXXXXXXXXX (неполный — с меньшим числом цифр), пусто — если цифр нет. */
  onChange: (value: string) => void;
};

/** Поле телефона с маской «+7 (XXX) XXX-XX-XX». Другие коды стран ввести нельзя. */
export const PhoneInput = forwardRef<HTMLInputElement, Props>(function PhoneInput(
  { value, onChange, placeholder = "+7 (900) 000-00-00", ...rest },
  ref,
) {
  const national = nationalDigits(value);
  const display = maskRuPhone(national);
  const prevDisplay = useRef(display);
  prevDisplay.current = display;

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const raw = e.target.value;
    // Префикс «+7» — часть маски, а не цифры номера (символ могли вставить и перед ним)
    const rest = raw.includes("+7") ? raw.replace("+7", "") : raw;
    let digits = rest.replace(/\D/g, "");
    if (digits.length > RU_PHONE_DIGITS && /^[78]/.test(digits)) digits = digits.slice(1);
    digits = digits.slice(0, RU_PHONE_DIGITS);
    // Стёрли символ маски (скобку, дефис) — стираем и предыдущую цифру
    if (digits === national && raw.length < prevDisplay.current.length) digits = digits.slice(0, -1);
    onChange(toCanonicalPhone(digits));
  };

  return (
    <input
      {...rest}
      ref={ref}
      type="tel"
      inputMode="tel"
      autoComplete={rest.autoComplete ?? "tel"}
      placeholder={placeholder}
      value={display}
      onChange={handleChange}
      onFocus={(e) => {
        // Пустое поле сразу получает неудаляемый код страны
        if (!national) e.currentTarget.placeholder = "+7 (";
        rest.onFocus?.(e);
      }}
      onBlur={(e) => {
        e.currentTarget.placeholder = placeholder;
        rest.onBlur?.(e);
      }}
    />
  );
});
