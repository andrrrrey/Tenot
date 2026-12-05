import { BadRequestException, Body, Controller, Get, HttpCode, Logger, Post, Req, ServiceUnavailableException } from '@nestjs/common';
import type { Request } from 'express';
import { clientIp } from '../auth/client-context';
import { Public } from '../auth/public.decorator';
import { SettingsService } from '../settings/settings.service';
import { CardLimitService } from './card-limit.service';

const VALIDATE_URL = 'https://smartcaptcha.yandexcloud.net/validate';

@Controller('captcha')
export class CaptchaController {
  private readonly log = new Logger('Captcha');

  constructor(private limits: CardLimitService, private settings: SettingsService) {}

  /** Настройки виджета для клиентов: provider (yandex | fake | off) и ключ клиента. */
  @Public()
  @Get('config')
  config() {
    return this.limits.captchaConfig();
  }

  /** Проверка токена SmartCaptcha; при успехе снимает лимит просмотров с IP на час. */
  @Public()
  @Post('verify')
  @HttpCode(200)
  async verify(@Body('token') token: unknown, @Req() req: Request) {
    if (typeof token !== 'string' || !token || token.length > 4096) throw new BadRequestException('Нет токена капчи');
    const ip = clientIp(req);
    const { provider } = await this.limits.captchaConfig();
    if (provider === 'off') return { ok: true };
    if (provider === 'yandex') {
      const secret = await this.settings.get('yandex.captcha.serverKey');
      if (!secret) throw new ServiceUnavailableException('Капча не настроена');
      let status: string | undefined;
      try {
        const res = await fetch(VALIDATE_URL, {
          method: 'POST',
          headers: { 'content-type': 'application/x-www-form-urlencoded' },
          body: new URLSearchParams({ secret, token, ip }).toString(),
          signal: AbortSignal.timeout(5000),
        });
        status = ((await res.json().catch(() => ({}))) as { status?: string }).status;
      } catch (e) {
        // Сервис проверки недоступен — по рекомендации Яндекса пропускаем пользователя
        this.log.warn(`SmartCaptcha validate failed: ${(e as Error).message}`);
        status = 'ok';
      }
      if (status !== 'ok') throw new BadRequestException('Проверка не пройдена, попробуйте ещё раз');
    }
    this.limits.pass(ip);
    return { ok: true };
  }
}
