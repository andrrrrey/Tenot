import { BadRequestException, Body, Controller, Get, Param, ParseIntPipe, Post, Put, Query, Req } from '@nestjs/common';
import type { Request } from 'express';
import { Public } from '../auth/public.decorator';
import { Roles } from '../auth/roles.decorator';
import { clientIp } from '../auth/client-context';
import { SettingsService } from '../settings/settings.service';
import { ListingTranslationService, TRANSLATION_LANGS, TranslationLang } from './listing-translation.service';
import { CategoryTranslationService } from './category-translation.service';
import { TranslationService } from './translation.service';
import { TranslateUnavailableError } from './translate.provider';

@Controller()
export class TranslationController {
  constructor(
    private listings: ListingTranslationService,
    private categories: CategoryTranslationService,
    private translator: TranslationService,
    private settings: SettingsService,
  ) {}

  /** Доступен ли перевод — клиенты прячут кнопку, если нет. */
  @Public()
  @Get('translation/status')
  async status() {
    return { enabled: await this.translator.isEnabled() };
  }

  @Public()
  @Get('listings/:id/translation')
  translateListing(@Param('id', ParseIntPipe) id: number, @Query('lang') lang: string, @Req() req: Request) {
    if (!TRANSLATION_LANGS.includes(lang as TranslationLang)) throw new BadRequestException('lang: en | ru');
    return this.listings.get(id, lang as TranslationLang, clientIp(req));
  }

  // ── Админка: настройки и ключи ─────────────────────────────────────────────

  @Roles('ADMIN')
  @Get('admin/settings')
  listSettings() {
    return this.settings.list();
  }

  @Roles('ADMIN')
  @Put('admin/settings')
  updateSettings(@Body('values') values: Record<string, string | null>, @Req() req: any) {
    if (!values || typeof values !== 'object' || Array.isArray(values)) throw new BadRequestException('values');
    return this.settings.update(values, req.user?.userId);
  }

  /** Проверка ключей: переводит тестовую фразу текущими настройками. */
  @Roles('ADMIN')
  @Post('admin/settings/test-translation')
  async testTranslation() {
    try {
      const [r] = await this.translator.translateMany(['Продаю велосипед в отличном состоянии'], 'en');
      return { ok: true, text: r.text };
    } catch (e) {
      return { ok: false, error: e instanceof TranslateUnavailableError ? e.message : 'Ошибка перевода' };
    }
  }

  @Roles('ADMIN')
  @Get('admin/translation/categories')
  categoriesStatus() {
    return this.categories.status();
  }

  @Roles('ADMIN')
  @Post('admin/translation/categories')
  translateCategories() {
    return this.categories.start();
  }
}
