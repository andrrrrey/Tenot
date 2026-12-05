import { ForbiddenException } from '@nestjs/common';
import { normalizeRuPhone } from '../auth/otp/phone.util';

/** Код ошибки, по которому сайт и приложение разлогинивают пользователя и показывают экран блокировки. */
export const ACCOUNT_BLOCKED = 'ACCOUNT_BLOCKED';

export class AccountBlockedException extends ForbiddenException {
  constructor(reason?: string | null) {
    super({ statusCode: 403, code: ACCOUNT_BLOCKED, message: 'Аккаунт заблокирован', reason: reason || null });
  }
}

/** Телефон в едином виде 7XXXXXXXXXX — для сравнения с черным списком. */
export function phoneKey(raw: string | null | undefined): string | null {
  if (!raw) return null;
  const p = normalizeRuPhone(raw);
  if (p) return p.slice(1);
  const digits = raw.replace(/\D/g, '');
  return digits.length >= 6 ? digits : null;
}

/**
 * Маска подсети по IP: IPv4 → a.b.c.0/24, IPv6 → первые 4 группы /64.
 * Хранится в карточке блокировки только для истории — блокировки по IP нет.
 */
export function ipMask(ip: string | null | undefined): string | null {
  if (!ip) return null;
  const v = ip.trim().replace(/^::ffff:/i, '');
  const v4 = v.match(/^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.\d{1,3}$/);
  if (v4) return `${v4[1]}.${v4[2]}.${v4[3]}.0/24`;
  if (v.includes(':')) {
    const [head] = v.split('::');
    const groups = (v.includes('::') ? head : v).split(':').filter(Boolean);
    const full = [...groups, '0', '0', '0', '0'].slice(0, 4);
    return `${full.join(':')}::/64`;
  }
  return null;
}
