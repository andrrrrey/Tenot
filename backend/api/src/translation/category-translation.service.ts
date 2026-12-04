import { ConflictException, Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { TranslationService } from './translation.service';

export type CategoryJobStatus = {
  running: boolean;
  startedAt: string | null;
  finishedAt: string | null;
  strings: number;
  categories: number;
  fields: number;
  error: string | null;
};

/**
 * Заполняет пустые EN-названия категорий, подписей и вариантов полей через переводчик.
 * Уже заполненные вручную значения не трогает. Одинаковые строки переводятся один раз.
 */
@Injectable()
export class CategoryTranslationService {
  private readonly logger = new Logger(CategoryTranslationService.name);
  private state: CategoryJobStatus = {
    running: false, startedAt: null, finishedAt: null, strings: 0, categories: 0, fields: 0, error: null,
  };

  constructor(private prisma: PrismaService, private translator: TranslationService) {}

  status() {
    return this.state;
  }

  start() {
    if (this.state.running) throw new ConflictException('Перевод категорий уже выполняется');
    this.state = {
      running: true, startedAt: new Date().toISOString(), finishedAt: null, strings: 0, categories: 0, fields: 0, error: null,
    };
    this.run()
      .catch((e) => {
        this.state.error = (e as Error).message;
        this.logger.error(`Перевод категорий прерван: ${(e as Error).message}`);
      })
      .finally(() => {
        this.state.running = false;
        this.state.finishedAt = new Date().toISOString();
      });
    return this.state;
  }

  private async run() {
    const categories = await this.prisma.category.findMany({ where: { nameEn: null }, select: { id: true, name: true } });
    // Фильтр по JSON-null в Prisma неудобен — полей немного, отбираем в памяти
    const fields = (
      await this.prisma.categoryField.findMany({
        select: { id: true, label: true, labelEn: true, options: true, optionsEn: true },
      })
    ).filter((f) => f.labelEn == null || (f.optionsEn == null && Array.isArray(f.options) && f.options.length));

    const unique = new Set<string>();
    categories.forEach((c) => unique.add(c.name));
    for (const f of fields) {
      if (f.labelEn == null) unique.add(f.label);
      if (f.optionsEn == null && Array.isArray(f.options)) (f.options as unknown[]).forEach((o) => unique.add(String(o)));
    }
    const source = [...unique].filter((s) => s.trim());
    this.state.strings = source.length;
    if (!source.length) return;

    const dict = new Map<string, string>();
    const res = await this.translator.translateMany(source, 'en', 'ru');
    source.forEach((s, i) => dict.set(s, res[i]?.text?.trim() || s));

    for (const c of categories) {
      await this.prisma.category.update({ where: { id: c.id }, data: { nameEn: dict.get(c.name) ?? null } });
      this.state.categories++;
    }
    for (const f of fields) {
      const data: { labelEn?: string; optionsEn?: string[] } = {};
      if (f.labelEn == null) data.labelEn = dict.get(f.label) ?? f.label;
      if (f.optionsEn == null && Array.isArray(f.options) && f.options.length) {
        data.optionsEn = (f.options as unknown[]).map((o) => dict.get(String(o)) ?? String(o));
      }
      if (Object.keys(data).length) {
        await this.prisma.categoryField.update({ where: { id: f.id }, data });
        this.state.fields++;
      }
    }
    this.logger.log(`Категории переведены: ${this.state.categories} категорий, ${this.state.fields} полей, ${source.length} строк`);
  }
}
