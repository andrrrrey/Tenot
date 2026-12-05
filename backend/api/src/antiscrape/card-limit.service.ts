import { HttpException, HttpStatus, Injectable, OnModuleDestroy } from '@nestjs/common';
import { SettingsService } from '../settings/settings.service';

const HOUR = 3600_000;
const MAX_TRACKED = 200_000;

export const CAPTCHA_REQUIRED = 'CAPTCHA_REQUIRED';

type Entry = { windowStart: number; count: number; passedUntil: number };

/**
 * Лимит просмотров карточек объявлений с одного IP (п. 2.15).
 * После превышения порога за час — капча (если включена) или 429. Пройденная капча
 * снимает ограничение с IP на час.
 *
 * Счётчики — в памяти процесса: при одном инстансе API этого достаточно; при
 * масштабировании на несколько инстансов их нужно перенести в Redis.
 */
@Injectable()
export class CardLimitService implements OnModuleDestroy {
  private readonly entries = new Map<string, Entry>();
  private readonly timer: NodeJS.Timeout;

  constructor(private settings: SettingsService) {
    this.timer = setInterval(() => this.prune(), 10 * 60 * 1000);
    this.timer.unref();
  }

  onModuleDestroy() {
    clearInterval(this.timer);
  }

  async captchaConfig() {
    const provider = (await this.settings.get('captcha.provider')) ?? 'off';
    const siteKey = (await this.settings.get('yandex.captcha.siteKey')) ?? '';
    // Без ключа клиента показать SmartCaptcha нельзя — считаем выключенной
    const enabled = provider === 'fake' || (provider === 'yandex' && !!siteKey);
    return { provider: enabled ? provider : 'off', siteKey: enabled && provider === 'yandex' ? siteKey : '' };
  }

  /** Засчитать просмотр карточки; бросает 429 (с кодом CAPTCHA_REQUIRED, если капча включена). */
  async hit(ip: string) {
    const limit = Number(await this.settings.get('antiscrape.cardsPerHour'));
    if (!Number.isFinite(limit) || limit <= 0) return;
    const now = Date.now();
    let e = this.entries.get(ip);
    if (!e || now - e.windowStart >= HOUR) {
      e = { windowStart: now, count: 0, passedUntil: e?.passedUntil ?? 0 };
      if (this.entries.size >= MAX_TRACKED) this.prune(true);
      this.entries.set(ip, e);
    }
    if (e.passedUntil > now) return;
    e.count++;
    if (e.count <= limit) return;

    const retryAfter = Math.ceil((e.windowStart + HOUR - now) / 1000);
    const captcha = await this.captchaConfig();
    if (captcha.provider === 'off') {
      throw new HttpException(
        { statusCode: 429, message: 'Слишком много просмотров объявлений, попробуйте позже', retryAfter },
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }
    throw new HttpException(
      {
        statusCode: 429,
        code: CAPTCHA_REQUIRED,
        message: 'Подтвердите, что вы не робот',
        provider: captcha.provider,
        siteKey: captcha.siteKey,
      },
      HttpStatus.TOO_MANY_REQUESTS,
    );
  }

  /** Капча пройдена: снять ограничение с IP на час. */
  pass(ip: string) {
    const now = Date.now();
    this.entries.set(ip, { windowStart: now, count: 0, passedUntil: now + HOUR });
  }

  private prune(force = false) {
    const now = Date.now();
    for (const [ip, e] of this.entries) {
      if (now - e.windowStart >= HOUR && e.passedUntil <= now) this.entries.delete(ip);
    }
    // Защита памяти от потока уникальных IP: сбрасываем самые старые окна
    if (force && this.entries.size >= MAX_TRACKED) {
      const drop = Math.ceil(MAX_TRACKED / 10);
      let i = 0;
      for (const ip of this.entries.keys()) {
        if (i++ >= drop) break;
        this.entries.delete(ip);
      }
    }
  }
}
