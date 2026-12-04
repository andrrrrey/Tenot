import { Injectable, Logger } from '@nestjs/common';
import { SettingsService } from '../settings/settings.service';
import {
  FakeTranslateProvider,
  MAX_REQUEST_CHARS,
  TranslateProvider,
  TranslateResult,
  TranslateUnavailableError,
  YandexTranslateProvider,
} from './translate.provider';

/** Режет длинный текст на части ≤ max по абзацам/предложениям/пробелам. */
export function splitText(text: string, max = MAX_REQUEST_CHARS): string[] {
  const parts: string[] = [];
  let rest = text;
  while (rest.length > max) {
    const slice = rest.slice(0, max);
    let cut = Math.max(slice.lastIndexOf('\n'), slice.lastIndexOf('. ') + 1, slice.lastIndexOf(' '));
    if (cut < max / 2) cut = max;
    parts.push(rest.slice(0, cut));
    rest = rest.slice(cut);
  }
  parts.push(rest);
  return parts;
}

/**
 * Машинный перевод. Провайдер и ключи берутся из настроек админки при каждом вызове,
 * поэтому смена ключа в админке действует сразу, без перезапуска.
 */
@Injectable()
export class TranslationService {
  private readonly logger = new Logger(TranslationService.name);

  constructor(private settings: SettingsService) {}

  private async provider(): Promise<TranslateProvider | null> {
    const name = await this.settings.get('translate.provider');
    if (name === 'fake') return new FakeTranslateProvider();
    if (name !== 'yandex') return null;
    const apiKey = await this.settings.get('yandex.translate.apiKey');
    if (!apiKey) return null;
    return new YandexTranslateProvider({ apiKey, folderId: await this.settings.get('yandex.translate.folderId') });
  }

  async isEnabled() {
    return (await this.provider()) !== null;
  }

  /**
   * Перевод списка строк любой длины: длинные режутся на части, короткие объединяются
   * в запросы до MAX_REQUEST_CHARS. Порядок результатов совпадает с входом.
   */
  async translateMany(texts: string[], target: string, source?: string): Promise<TranslateResult[]> {
    const provider = await this.provider();
    if (!provider) throw new TranslateUnavailableError('Перевод не настроен');

    const pieces: { owner: number; text: string }[] = [];
    texts.forEach((t, i) => splitText(t).forEach((p) => pieces.push({ owner: i, text: p })));

    const out: TranslateResult[] = [];
    let batch: string[] = [];
    let size = 0;
    const flush = async () => {
      if (!batch.length) return;
      // Пустые строки API не переводит — отдаём как есть
      const nonEmpty = batch.map((t, i) => ({ t, i })).filter((x) => x.t.trim());
      const res = nonEmpty.length ? await provider.translate(nonEmpty.map((x) => x.t), target, source) : [];
      const full: TranslateResult[] = batch.map((t) => ({ text: t }));
      nonEmpty.forEach((x, k) => (full[x.i] = res[k] ?? { text: x.t }));
      out.push(...full);
      batch = [];
      size = 0;
    };
    for (const p of pieces) {
      if (size + p.text.length > MAX_REQUEST_CHARS) await flush();
      batch.push(p.text);
      size += p.text.length;
    }
    await flush();

    const merged: TranslateResult[] = texts.map(() => ({ text: '' }));
    pieces.forEach((p, k) => {
      merged[p.owner].text += out[k].text;
      merged[p.owner].detectedLanguageCode ??= out[k].detectedLanguageCode;
    });
    return merged;
  }
}
