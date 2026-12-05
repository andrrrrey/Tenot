/**
 * Проверка реквизитов компании / ИП с контрольными суммами.
 * Та же логика повторена в frontend/lib/legal.ts и mobile/lib/util/legal.dart — меняйте синхронно.
 */

export type LegalKind = 'COMPANY' | 'ENTREPRENEUR';

export type LegalInput = {
  kind: LegalKind;
  name: string;
  inn: string;
  kpp?: string | null;
  ogrn: string;
  legalAddress: string;
  bankName: string;
  bik: string;
  bankAccount: string;
  corrAccount: string;
  email?: string | null;
};

/** Код ошибки = имя поля; тексты — в LEGAL_ERRORS (сервер) и в словарях клиентов. */
export type LegalField = Exclude<keyof LegalInput, 'kind'>;

const digits = (s: string, n: number) => new RegExp(`^\\d{${n}}$`).test(s);

function weighted(s: string, weights: number[]): number {
  return weights.reduce((sum, w, i) => sum + w * Number(s[i]), 0);
}

/** ИНН: 10 цифр у компании, 12 — у ИП (физлица); контрольные цифры по алгоритму ФНС. */
export function isValidInn(inn: string, kind?: LegalKind): boolean {
  if (digits(inn, 10)) {
    if (kind === 'ENTREPRENEUR') return false;
    return (weighted(inn, [2, 4, 10, 3, 5, 9, 4, 6, 8]) % 11) % 10 === Number(inn[9]);
  }
  if (digits(inn, 12)) {
    if (kind === 'COMPANY') return false;
    const n11 = (weighted(inn, [7, 2, 4, 10, 3, 5, 9, 4, 6, 8]) % 11) % 10;
    const n12 = (weighted(inn, [3, 7, 2, 4, 10, 3, 5, 9, 4, 6, 8]) % 11) % 10;
    return n11 === Number(inn[10]) && n12 === Number(inn[11]);
  }
  return false;
}

/** ОГРН (13 цифр, компания) или ОГРНИП (15 цифр, ИП): последняя цифра — остаток от деления. */
export function isValidOgrn(ogrn: string, kind?: LegalKind): boolean {
  if (digits(ogrn, 13) && kind !== 'ENTREPRENEUR') {
    return Number(BigInt(ogrn.slice(0, 12)) % 11n % 10n) === Number(ogrn[12]);
  }
  if (digits(ogrn, 15) && kind !== 'COMPANY') {
    return Number(BigInt(ogrn.slice(0, 14)) % 13n % 10n) === Number(ogrn[14]);
  }
  return false;
}

/** КПП: 9 знаков, 5-й и 6-й могут быть заглавными латинскими буквами. */
export function isValidKpp(kpp: string): boolean {
  return /^\d{4}[\dA-Z]{2}\d{3}$/.test(kpp);
}

/** БИК банка в России: 9 цифр, начинается с 04. */
export function isValidBik(bik: string): boolean {
  return digits(bik, 9) && bik.startsWith('04');
}

const ACCOUNT_WEIGHTS = Array.from({ length: 23 }, (_, i) => [7, 1, 3][i % 3]);

/** Расчётный счёт: 20 цифр, контрольный ключ вместе с тремя последними цифрами БИК. */
export function isValidBankAccount(account: string, bik: string): boolean {
  if (!digits(account, 20) || !isValidBik(bik)) return false;
  return weighted(bik.slice(-3) + account, ACCOUNT_WEIGHTS) % 10 === 0;
}

/** Корреспондентский счёт: 20 цифр, начинается с 301, ключ вместе с «0» и 5–6 цифрами БИК. */
export function isValidCorrAccount(account: string, bik: string): boolean {
  if (!digits(account, 20) || !account.startsWith('301') || !isValidBik(bik)) return false;
  return weighted('0' + bik.slice(4, 6) + account, ACCOUNT_WEIGHTS) % 10 === 0;
}

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

/** Убирает пробелы в числовых полях и лишние пробелы в текстовых. */
export function normalizeLegal(input: LegalInput): LegalInput {
  const num = (s: unknown) => String(s ?? '').replace(/\s+/g, '');
  const text = (s: unknown) => String(s ?? '').trim().replace(/\s+/g, ' ');
  const kpp = num(input.kpp).toUpperCase();
  const email = text(input.email);
  return {
    kind: input.kind,
    name: text(input.name),
    inn: num(input.inn),
    kpp: input.kind === 'COMPANY' ? kpp : null,
    ogrn: num(input.ogrn),
    legalAddress: text(input.legalAddress),
    bankName: text(input.bankName),
    bik: num(input.bik),
    bankAccount: num(input.bankAccount),
    corrAccount: num(input.corrAccount),
    email: email || null,
  };
}

/** Поля с ошибками (пустой список — всё верно). Вход должен быть нормализован. */
export function validateLegal(v: LegalInput): LegalField[] {
  const bad: LegalField[] = [];
  if (v.name.length < 2 || v.name.length > 300) bad.push('name');
  if (!isValidInn(v.inn, v.kind)) bad.push('inn');
  if (v.kind === 'COMPANY' && !isValidKpp(v.kpp ?? '')) bad.push('kpp');
  if (!isValidOgrn(v.ogrn, v.kind)) bad.push('ogrn');
  if (v.legalAddress.length < 5 || v.legalAddress.length > 500) bad.push('legalAddress');
  if (v.bankName.length < 2 || v.bankName.length > 200) bad.push('bankName');
  if (!isValidBik(v.bik)) bad.push('bik');
  if (!isValidBankAccount(v.bankAccount, v.bik)) bad.push('bankAccount');
  if (!isValidCorrAccount(v.corrAccount, v.bik)) bad.push('corrAccount');
  if (v.email && (!EMAIL_RE.test(v.email) || v.email.length > 200)) bad.push('email');
  return bad;
}

export const LEGAL_ERRORS: Record<LegalField, string> = {
  name: 'Укажите наименование',
  inn: 'Неверный ИНН',
  kpp: 'Неверный КПП',
  ogrn: 'Неверный ОГРН / ОГРНИП',
  legalAddress: 'Укажите юридический адрес',
  bankName: 'Укажите банк',
  bik: 'Неверный БИК',
  bankAccount: 'Неверный расчётный счёт (проверьте и БИК)',
  corrAccount: 'Неверный корреспондентский счёт (проверьте и БИК)',
  email: 'Неверный email',
};
