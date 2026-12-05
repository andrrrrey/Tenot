/**
 * Приводит российский мобильный номер к виду 79XXXXXXXXX.
 * Возвращает null для любых других номеров — отправка на зарубежные
 * и платные направления закрыта (основной вектор SMS-pumping).
 */
export function normalizeRuMobile(raw: string): string | null {
  let digits = String(raw ?? '').replace(/\D/g, '');
  if (digits.length === 11 && digits.startsWith('8')) digits = '7' + digits.slice(1);
  if (digits.length === 10 && digits.startsWith('9')) digits = '7' + digits;
  return /^79\d{9}$/.test(digits) ? digits : null;
}

/**
 * Номер для профиля: только код +7 (мобильные и городские), 10 цифр после кода.
 * Возвращает каноничный вид +7XXXXXXXXXX или null, если номер не российский.
 */
export function normalizeRuPhone(raw: string): string | null {
  let digits = String(raw ?? '').replace(/\D/g, '');
  if (digits.length === 11 && digits.startsWith('8')) digits = '7' + digits.slice(1);
  if (digits.length === 10) digits = '7' + digits;
  return /^7\d{10}$/.test(digits) ? `+${digits}` : null;
}
