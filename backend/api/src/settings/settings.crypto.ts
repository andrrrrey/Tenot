import { createCipheriv, createDecipheriv, createHash, randomBytes } from 'crypto';

/**
 * Шифрование секретных настроек (API-ключей) в БД: AES-256-GCM.
 * Ключ — из SETTINGS_ENCRYPTION_KEY, иначе из JWT_SECRET. Если его сменить, сохранённые
 * секреты перестанут расшифровываться — их нужно будет ввести в админке заново.
 */
const PREFIX = 'enc:v1:';

function key(): Buffer {
  const secret = process.env.SETTINGS_ENCRYPTION_KEY || process.env.JWT_SECRET || '';
  if (!secret) throw new Error('SETTINGS_ENCRYPTION_KEY (или JWT_SECRET) не задан — секреты нельзя сохранить');
  return createHash('sha256').update(`tenot-settings:${secret}`).digest();
}

export function encryptSecret(plain: string): string {
  const iv = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key(), iv);
  const data = Buffer.concat([cipher.update(plain, 'utf8'), cipher.final()]);
  return PREFIX + Buffer.concat([iv, cipher.getAuthTag(), data]).toString('base64');
}

/** null — значение не удалось расшифровать (сменился ключ шифрования). */
export function decryptSecret(stored: string): string | null {
  if (!stored.startsWith(PREFIX)) return stored;
  try {
    const buf = Buffer.from(stored.slice(PREFIX.length), 'base64');
    const decipher = createDecipheriv('aes-256-gcm', key(), buf.subarray(0, 12));
    decipher.setAuthTag(buf.subarray(12, 28));
    return Buffer.concat([decipher.update(buf.subarray(28)), decipher.final()]).toString('utf8');
  } catch {
    return null;
  }
}

/** «••••••1a2b» — для показа в админке без раскрытия ключа. */
export function maskSecret(value: string): string {
  return value.length <= 8 ? '••••••' : `••••••${value.slice(-4)}`;
}
