import { Logger } from '@nestjs/common';

export type TranslateResult = { text: string; detectedLanguageCode?: string };

export interface TranslateProvider {
  readonly name: string;
  /** Тексты одного запроса — не длиннее MAX_REQUEST_CHARS в сумме. */
  translate(texts: string[], target: string, source?: string): Promise<TranslateResult[]>;
}

/** Ошибка, которую можно показать пользователю как «перевод временно недоступен». */
export class TranslateUnavailableError extends Error {}

/** Лимит Yandex Cloud Translate — 10 000 символов на запрос; держим запас. */
export const MAX_REQUEST_CHARS = 9000;

/** Yandex Cloud Translate API v2: https://yandex.cloud/ru/docs/translate/api-ref/Translation/translate */
export class YandexTranslateProvider implements TranslateProvider {
  readonly name = 'yandex';
  private readonly logger = new Logger('YandexTranslate');

  constructor(private readonly opts: { apiKey: string; folderId?: string }) {}

  async translate(texts: string[], target: string, source?: string): Promise<TranslateResult[]> {
    let res: Response;
    try {
      res = await fetch('https://translate.api.cloud.yandex.net/translate/v2/translate', {
        method: 'POST',
        headers: { 'content-type': 'application/json', authorization: `Api-Key ${this.opts.apiKey}` },
        body: JSON.stringify({
          texts,
          targetLanguageCode: target,
          format: 'PLAIN_TEXT',
          ...(source ? { sourceLanguageCode: source } : {}),
          ...(this.opts.folderId ? { folderId: this.opts.folderId } : {}),
        }),
        signal: AbortSignal.timeout(15_000),
      });
    } catch (e) {
      this.logger.error(`Запрос к Yandex Translate не удался: ${(e as Error).message}`);
      throw new TranslateUnavailableError('Сервис перевода не отвечает');
    }
    const data: any = await res.json().catch(() => null);
    if (!res.ok || !Array.isArray(data?.translations)) {
      // Текст ответа Яндекса пишем в лог (без ключа) — по нему видно, что не так с ключом/каталогом
      const reason = `HTTP ${res.status} ${data?.message ?? ''}`.trim();
      this.logger.error(`Yandex Translate: ${reason}`);
      throw new TranslateUnavailableError(`Yandex Translate: ${reason}`);
    }
    return data.translations.map((t: any) => ({ text: String(t.text ?? ''), detectedLanguageCode: t.detectedLanguageCode }));
  }
}

/** Для разработки и тестов: «переводит», добавляя метку языка. */
export class FakeTranslateProvider implements TranslateProvider {
  readonly name = 'fake';
  async translate(texts: string[], target: string): Promise<TranslateResult[]> {
    return texts.map((t) => ({ text: t.trim() ? `[${target}] ${t}` : t, detectedLanguageCode: target === 'ru' ? 'en' : 'ru' }));
  }
}
