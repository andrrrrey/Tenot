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
};

export const SETTING_GROUPS: Record<string, string> = {
  translate: 'Автоперевод объявлений (Yandex Cloud Translate)',
};

export const SETTINGS: SettingDef[] = [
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
];

export const SETTINGS_BY_KEY = new Map(SETTINGS.map((s) => [s.key, s]));
