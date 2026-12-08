/**
 * Список настроек, которые администратор меняет в разделе «Настройки и ключи» админки.
 * Чтобы добавить новый ключ (например, для другого сервиса), достаточно описать его здесь:
 * он сразу появится в админке, а код читает его через SettingsService.get(key).
 * Если значение в админке не задано, используется переменная окружения env (если указана), затем default.
 */
export type SettingDef = {
  key: string;
  group: string;
  label: string;
  hint?: string;
  /** Секрет: хранится зашифрованным, в админку отдаётся только маска. */
  secret?: boolean;
  type?: 'text' | 'select';
  options?: { value: string; label: string }[];
  env?: string;
  default?: string;
  /** Не показывать в разделе «Настройки и ключи» (редактируется в другом месте админки). */
  hidden?: boolean;
};

export const SETTING_GROUPS: Record<string, string> = {
  translate: 'Автоперевод объявлений (Yandex Cloud Translate)',
  watermark: 'Водяной знак на фото и видео объявлений',
  antiscrape: 'Защита от парсинга (лимиты и Yandex SmartCaptcha)',
};

export const SETTINGS: SettingDef[] = [
  // Виртуальная категория «Объявления 360°» — редактируется на странице «Категории» админки
  {
    key: 'category360.showOnHome',
    group: 'category360',
    label: 'Показывать «Объявления 360°» на главной',
    type: 'select',
    options: [
      { value: 'on', label: 'Показывать' },
      { value: 'off', label: 'Скрыть' },
    ],
    default: 'on',
    hidden: true,
  },
  { key: 'category360.imageUrl', group: 'category360', label: 'Картинка категории 360°', hidden: true },
  {
    key: 'translate.provider',
    group: 'translate',
    label: 'Сервис перевода',
    type: 'select',
    options: [
      { value: 'yandex', label: 'Yandex Cloud Translate' },
      { value: 'off', label: 'Выключен' },
      { value: 'fake', label: 'Тестовый (без внешнего API, для разработки)' },
    ],
    env: 'TRANSLATE_PROVIDER',
    default: 'yandex',
  },
  {
    key: 'yandex.translate.apiKey',
    group: 'translate',
    label: 'API-ключ Yandex Cloud',
    hint: 'API-ключ сервисного аккаунта с ролью ai.translate.user (консоль Yandex Cloud → Сервисные аккаунты → Создать API-ключ).',
    secret: true,
    env: 'YANDEX_TRANSLATE_API_KEY',
  },
  {
    key: 'yandex.translate.folderId',
    group: 'translate',
    label: 'ID каталога (folderId)',
    hint: 'Идентификатор каталога Yandex Cloud, например b1g…; для API-ключа сервисного аккаунта можно не указывать.',
    env: 'YANDEX_FOLDER_ID',
  },
  {
    key: 'watermark.enabled',
    group: 'watermark',
    label: 'Водяной знак',
    hint: 'Наносится сеткой по всему кадру на фото, видео, 360°-кадры, панорамы и планы, загружаемые после включения.',
    type: 'select',
    options: [
      { value: 'on', label: 'Включён' },
      { value: 'off', label: 'Выключен' },
    ],
    default: 'on',
  },
  {
    key: 'watermark.text',
    group: 'watermark',
    label: 'Текст',
    default: 'tenot.ru',
  },
  {
    key: 'watermark.opacity',
    group: 'watermark',
    label: 'Непрозрачность, %',
    hint: 'От 5 до 40. Рекомендуется 12–18: надпись видна, но не мешает рассмотреть товар.',
    default: '16',
  },
  {
    key: 'antiscrape.cardsPerHour',
    group: 'antiscrape',
    label: 'Просмотров карточек в час с одного IP',
    hint: 'После превышения посетителю показывается капча. Партнёры и администраторы не ограничиваются. 0 — без ограничения.',
    default: '300',
  },
  {
    key: 'captcha.provider',
    group: 'antiscrape',
    label: 'Капча',
    hint: 'Пока капча выключена, при превышении лимита API отвечает «слишком много запросов».',
    type: 'select',
    options: [
      { value: 'yandex', label: 'Yandex SmartCaptcha' },
      { value: 'off', label: 'Выключена' },
      { value: 'fake', label: 'Тестовая (принимает любой токен, для разработки)' },
    ],
    env: 'CAPTCHA_PROVIDER',
    default: 'off',
  },
  {
    key: 'yandex.captcha.siteKey',
    group: 'antiscrape',
    label: 'Ключ клиента SmartCaptcha',
    hint: 'Консоль Yandex Cloud → SmartCaptcha → капча → «Ключ клиента». В домены капчи добавьте tenot.ru.',
    env: 'YANDEX_CAPTCHA_SITE_KEY',
  },
  {
    key: 'yandex.captcha.serverKey',
    group: 'antiscrape',
    label: 'Ключ сервера SmartCaptcha',
    secret: true,
    env: 'YANDEX_CAPTCHA_SERVER_KEY',
  },
];

export const SETTINGS_BY_KEY = new Map(SETTINGS.map((s) => [s.key, s]));
