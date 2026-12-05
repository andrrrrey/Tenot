export const API_BASE = '/api/proxy';

/**
 * Типы ошибок API
 */
export class ApiError extends Error {
  constructor(
    public statusCode: number,
    message: string,
    public errorCode?: string,
    /** Тело ответа с ошибкой (например, reason блокировки, siteKey капчи) */
    public data?: any
  ) {
    super(message);
    this.name = 'ApiError';
  }

  get isUnauthorized() {
    return this.statusCode === 401;
  }

  get isForbidden() {
    return this.statusCode === 403;
  }

  get isAuthError() {
    return this.statusCode === 401 || this.statusCode === 403;
  }
}

/**
 * Обработчик ошибок авторизации (можно переопределить в компоненте)
 */
let authErrorHandler: ((error: ApiError) => void) | null = null;

export function setAuthErrorHandler(handler: (error: ApiError) => void) {
  authErrorHandler = handler;
}

export function clearAuthErrorHandler() {
  authErrorHandler = null;
}

/**
 * Анти-парсинг (п. 2.15): при ответе 429 CAPTCHA_REQUIRED показывается капча
 * (компонент CaptchaProvider). Если пройдена — исходный запрос повторяется.
 */
export type CaptchaChallenge = { provider: string; siteKey: string };
let captchaHandler: ((challenge: CaptchaChallenge) => Promise<boolean>) | null = null;

export function setCaptchaHandler(handler: ((challenge: CaptchaChallenge) => Promise<boolean>) | null) {
  captchaHandler = handler;
}

/** Разбор ответа с ошибкой: текст, код (code от API или error) и тело. */
async function readError(res: Response): Promise<ApiError> {
  let errorMessage = `HTTP ${res.status}`;
  let errorCode: string | undefined;
  let data: any;
  const text = await res.text().catch(() => '');
  try {
    data = JSON.parse(text);
    // class-validator отдаёт список сообщений
    const msg = Array.isArray(data.message) ? data.message.join('; ') : data.message;
    errorMessage = msg || data.error || errorMessage;
    errorCode = data.code || data.error;
  } catch {
    if (text) errorMessage = text;
  }
  return new ApiError(res.status, errorMessage, errorCode, data);
}

/** true — капча пройдена и запрос можно повторить. */
async function solveCaptcha(error: ApiError) {
  if (error.statusCode !== 429 || error.errorCode !== 'CAPTCHA_REQUIRED' || !captchaHandler) return false;
  try {
    return await captchaHandler({ provider: error.data?.provider ?? 'yandex', siteKey: error.data?.siteKey ?? '' });
  } catch {
    return false;
  }
}

/**
 * Базовая функция для API-запросов с единообразной обработкой ошибок
 */
async function apiFetch<T>(path: string, init?: RequestInit, retried = false): Promise<T> {
  const res = await fetch(`${API_BASE}${path.startsWith('/') ? '' : '/'}${path}`, {
    ...init,
    headers: {
      ...(init?.headers || {}),
      'content-type': 'application/json',
    },
    // Mutations always bypass cache; GETs use browser's HTTP cache by default
    cache: init?.cache ?? (init?.method && init.method !== 'GET' ? 'no-store' : 'default'),
  });

  if (!res.ok) {
    const apiError = await readError(res);

    if (!retried && (await solveCaptcha(apiError))) return apiFetch<T>(path, init, true);

    // Вызываем глобальный обработчик для ошибок авторизации
    if (apiError.isAuthError && authErrorHandler) {
      authErrorHandler(apiError);
    }

    throw apiError;
  }

  return (await res.json()) as T;
}

/**
 * Отправка FormData (multipart/form-data) — для загрузки файлов.
 * Content-Type не выставляется вручную, чтобы браузер сам добавил boundary.
 */
async function apiUpload<T>(path: string, method: string, formData: FormData): Promise<T> {
  const res = await fetch(`${API_BASE}${path.startsWith('/') ? '' : '/'}${path}`, {
    method,
    body: formData,
    cache: 'no-store',
  });

  if (!res.ok) {
    const apiError = await readError(res);
    if (apiError.isAuthError && authErrorHandler) {
      authErrorHandler(apiError);
    }
    throw apiError;
  }

  return (await res.json()) as T;
}

export const api = {
  get: <T>(path: string) => apiFetch<T>(path),
  post: <T>(path: string, body?: any) =>
    apiFetch<T>(path, { method: 'POST', body: JSON.stringify(body ?? {}) }),
  patch: <T>(path: string, body?: any) =>
    apiFetch<T>(path, { method: 'PATCH', body: JSON.stringify(body ?? {}) }),
  put: <T>(path: string, body?: any) =>
    apiFetch<T>(path, { method: 'PUT', body: JSON.stringify(body ?? {}) }),
  del: <T>(path: string) => apiFetch<T>(path, { method: 'DELETE' }),
  upload: <T>(path: string, formData: FormData, method: 'POST' | 'PATCH' = 'POST') =>
    apiUpload<T>(path, method, formData),
};
