import { BadRequestException, Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { decryptSecret, encryptSecret, maskSecret } from './settings.crypto';
import { SETTING_GROUPS, SETTINGS, SETTINGS_BY_KEY } from './settings.registry';

const REFRESH_MS = 60_000;

/** Настройки из админки (таблица AppSetting) с запасным значением из env и кэшем в памяти. */
@Injectable()
export class SettingsService implements OnModuleInit {
  private readonly logger = new Logger(SettingsService.name);
  private cache = new Map<string, string>();
  private loadedAt = 0;

  constructor(private prisma: PrismaService) {}

  async onModuleInit() {
    await this.reload().catch((e) => this.logger.error(`Не удалось загрузить настройки: ${(e as Error).message}`));
  }

  private async reload() {
    const rows = await this.prisma.appSetting.findMany();
    const next = new Map<string, string>();
    for (const r of rows) {
      const def = SETTINGS_BY_KEY.get(r.key);
      const value = def?.secret ? decryptSecret(r.value) : r.value;
      if (value === null) {
        this.logger.warn(`Настройку ${r.key} не удалось расшифровать — введите её в админке заново`);
        continue;
      }
      next.set(r.key, value);
    }
    this.cache = next;
    this.loadedAt = Date.now();
  }

  /** Значение настройки: админка → env → default. Пустая строка считается «не задано». */
  async get(key: string): Promise<string | undefined> {
    if (Date.now() - this.loadedAt > REFRESH_MS) await this.reload().catch(() => undefined);
    return this.resolve(key).value;
  }

  private resolve(key: string): { value?: string; source: 'admin' | 'env' | 'default' | 'none' } {
    const def = SETTINGS_BY_KEY.get(key);
    const db = this.cache.get(key);
    if (db) return { value: db, source: 'admin' };
    const env = def?.env ? process.env[def.env]?.trim() : undefined;
    if (env) return { value: env, source: 'env' };
    if (def?.default) return { value: def.default, source: 'default' };
    return { source: 'none' };
  }

  /** Для админки: секреты — только маской. */
  async list() {
    await this.reload();
    return {
      groups: SETTING_GROUPS,
      settings: SETTINGS.filter((def) => !def.hidden).map((def) => {
        const { value, source } = this.resolve(def.key);
        return {
          key: def.key,
          group: def.group,
          label: def.label,
          hint: def.hint ?? null,
          secret: !!def.secret,
          type: def.type ?? 'text',
          options: def.options ?? null,
          env: def.env ?? null,
          source,
          isSet: value !== undefined,
          value: def.secret ? (value ? maskSecret(value) : null) : value ?? null,
        };
      }),
    };
  }

  /** values: ключ → новое значение; null или '' — удалить значение из админки (вернуться к env/default). */
  async update(values: Record<string, string | null>, userId?: number) {
    for (const [key, raw] of Object.entries(values)) {
      const def = SETTINGS_BY_KEY.get(key);
      if (!def) throw new BadRequestException(`Неизвестная настройка: ${key}`);
      const value = raw == null ? '' : String(raw).trim();
      if (value.length > 4000) throw new BadRequestException(`Слишком длинное значение: ${def.label}`);
      if (def.options && value && !def.options.some((o) => o.value === value)) {
        throw new BadRequestException(`Недопустимое значение: ${def.label}`);
      }
      if (!value) {
        await this.prisma.appSetting.deleteMany({ where: { key } });
        continue;
      }
      const stored = def.secret ? encryptSecret(value) : value;
      await this.prisma.appSetting.upsert({
        where: { key },
        create: { key, value: stored, updatedBy: userId ?? null },
        update: { value: stored, updatedBy: userId ?? null },
      });
      this.logger.log(`Настройка ${key} изменена администратором #${userId ?? '?'}`);
    }
    return this.list();
  }
}
