import { HttpException, HttpStatus, Injectable, NotFoundException, ServiceUnavailableException } from '@nestjs/common';
import { createHash } from 'crypto';
import { PrismaService } from '../prisma/prisma.service';
import { TranslationService } from './translation.service';
import { TranslateUnavailableError } from './translate.provider';

export const TRANSLATION_LANGS = ['en', 'ru'] as const;
export type TranslationLang = (typeof TRANSLATION_LANGS)[number];

/** Не более стольких новых (не из кэша) переводов в минуту с одного IP. */
const PER_IP_PER_MINUTE = 30;
const MAX_SOURCE_CHARS = 30_000;

export type ListingTranslationDto = {
  lang: TranslationLang;
  sourceLang: string | null;
  title: string;
  description: string;
  cached: boolean;
};

@Injectable()
export class ListingTranslationService {
  private hits = new Map<string, number[]>();
  private inflight = new Map<string, Promise<ListingTranslationDto>>();

  constructor(private prisma: PrismaService, private translator: TranslationService) {}

  private hash(title: string, description: string) {
    return createHash('sha256').update(`${title}\n\u0000${description}`).digest('hex');
  }

  private checkRate(ip: string) {
    const now = Date.now();
    const recent = (this.hits.get(ip) ?? []).filter((t) => now - t < 60_000);
    if (recent.length >= PER_IP_PER_MINUTE) {
      throw new HttpException('Слишком много запросов перевода, попробуйте через минуту', HttpStatus.TOO_MANY_REQUESTS);
    }
    recent.push(now);
    this.hits.set(ip, recent);
    if (this.hits.size > 10_000) this.hits.clear();
  }

  /** Перевод заголовка и описания; повторные запросы — из кэша, пока текст объявления не изменился. */
  async get(listingId: number, lang: TranslationLang, ip: string): Promise<ListingTranslationDto> {
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: { title: true, description: true, status: true },
    });
    if (!listing || listing.status !== 'PUBLISHED') throw new NotFoundException('Listing not found');

    const sourceHash = this.hash(listing.title, listing.description);
    const cached = await this.prisma.listingTranslation.findUnique({ where: { listingId_lang: { listingId, lang } } });
    if (cached && cached.sourceHash === sourceHash) {
      return { lang, sourceLang: cached.sourceLang, title: cached.title, description: cached.description, cached: true };
    }

    const key = `${listingId}:${lang}:${sourceHash}`;
    const running = this.inflight.get(key);
    if (running) return running;

    this.checkRate(ip);
    if (listing.title.length + listing.description.length > MAX_SOURCE_CHARS) {
      throw new HttpException('Текст объявления слишком длинный для перевода', HttpStatus.PAYLOAD_TOO_LARGE);
    }

    const job = (async () => {
      let res;
      try {
        res = await this.translator.translateMany([listing.title, listing.description], lang);
      } catch (e) {
        if (e instanceof TranslateUnavailableError) {
          throw new ServiceUnavailableException('Перевод временно недоступен');
        }
        throw e;
      }
      const data = {
        sourceHash,
        sourceLang: res[0]?.detectedLanguageCode ?? res[1]?.detectedLanguageCode ?? null,
        title: res[0].text,
        description: res[1].text,
      };
      await this.prisma.listingTranslation.upsert({
        where: { listingId_lang: { listingId, lang } },
        create: { listingId, lang, ...data },
        update: data,
      });
      return { lang, sourceLang: data.sourceLang, title: data.title, description: data.description, cached: false };
    })();
    this.inflight.set(key, job);
    try {
      return await job;
    } finally {
      this.inflight.delete(key);
    }
  }
}
