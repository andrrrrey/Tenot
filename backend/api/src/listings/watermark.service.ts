import { Injectable, Logger, OnModuleDestroy, OnModuleInit, Optional } from '@nestjs/common';
import { execFile } from 'child_process';
import { existsSync, unlinkSync, writeFileSync } from 'fs';
import { extname, join } from 'path';
import sharp = require('sharp');
import { PrismaService } from '../prisma/prisma.service';
import { SettingsService } from '../settings/settings.service';

export type WatermarkOptions = { enabled: boolean; text: string; opacity: number };

const DEFAULTS: WatermarkOptions = { enabled: true, text: 'tenot.ru', opacity: 0.16 };
const VIDEO_TIMEOUT_MS = 10 * 60 * 1000;
const VIDEO_MAX_TRIES = 3;
const RETRY_EVERY_MS = 5 * 60 * 1000;

const escapeXml = (s: string) =>
  s.replace(/[<>&"']/g, (c) => ({ '<': '&lt;', '>': '&gt;', '&': '&amp;', '"': '&quot;', "'": '&apos;' })[c]!);

/**
 * SVG-слой размером с кадр: надпись повторяется сеткой по всему изображению под углом −30°
 * (как на фотобанках и площадках недвижимости), без отдельной надписи в углу.
 * Белый текст с лёгкой тёмной тенью читается и на светлом, и на тёмном фоне.
 * Размер шрифта — от площади кадра, поэтому на маленьком и большом фото знак выглядит одинаково.
 */
export function watermarkSvg(width: number, height: number, opts: Pick<WatermarkOptions, 'text' | 'opacity'>): Buffer {
  const text = escapeXml(opts.text);
  const fs = Math.max(12, Math.round(Math.sqrt(width * height) * 0.035));
  const textW = Math.round(fs * opts.text.length * 0.66);
  const tileW = textW + fs * 4;
  const tileH = Math.round(fs * 4.5);
  const shadow = Math.max(1, Math.round(fs * 0.05));
  const op = Math.min(1, Math.max(0, opts.opacity));
  const label = (x: number, y: number) =>
    `<text x="${x + shadow}" y="${y + shadow}" fill="#000" fill-opacity="${(op * 0.7).toFixed(3)}">${text}</text>` +
    `<text x="${x}" y="${y}" fill="#fff" fill-opacity="${op.toFixed(3)}">${text}</text>`;
  // Второй ряд сдвинут на полплитки (кирпичная кладка); копия слева — чтобы надпись не обрезалась на стыке плиток.
  const svg =
    `<svg xmlns="http://www.w3.org/2000/svg" width="${width}" height="${height}">` +
    `<defs><pattern id="wm" patternUnits="userSpaceOnUse" width="${tileW}" height="${tileH}" patternTransform="rotate(-30)">` +
    `<g font-family="DejaVu Sans, Arial, sans-serif" font-size="${fs}" font-weight="700">` +
    label(0, fs) + label(tileW / 2, fs + tileH / 2) + label(-tileW / 2, fs + tileH / 2) +
    `</g></pattern></defs><rect width="100%" height="100%" fill="url(#wm)"/></svg>`;
  return Buffer.from(svg);
}

/**
 * Водяной знак на медиа объявлений (п. 2.15): фото, видео, кадры 360°, панорамы и планы.
 * Чистый оригинал не сохраняется. Фото обрабатываются сразу при загрузке, видео — в фоне
 * через ffmpeg (пока видео не обработано, покупатели его не видят).
 */
@Injectable()
export class WatermarkService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(WatermarkService.name);
  private videoChain: Promise<unknown> = Promise.resolve();
  private videoRunning = false;
  private videoAgain = false;
  private retryTimer: NodeJS.Timeout | null = null;

  constructor(private prisma: PrismaService, @Optional() private settings?: SettingsService) {}

  onModuleInit() {
    // Видео, не обработанные до рестарта (деплой, сбой), — доделать после старта
    setTimeout(() => this.kickVideos(), 20_000).unref();
    this.retryTimer = setInterval(() => this.kickVideos(), RETRY_EVERY_MS);
    this.retryTimer.unref();
  }

  onModuleDestroy() {
    if (this.retryTimer) clearInterval(this.retryTimer);
  }

  async options(): Promise<WatermarkOptions> {
    if (!this.settings) return DEFAULTS;
    const [enabled, text, opacity] = await Promise.all([
      this.settings.get('watermark.enabled'),
      this.settings.get('watermark.text'),
      this.settings.get('watermark.opacity'),
    ]);
    const pct = Number(opacity);
    return {
      enabled: enabled !== 'off',
      text: (text || DEFAULTS.text).trim().slice(0, 40) || DEFAULTS.text,
      opacity: Number.isFinite(pct) ? Math.min(40, Math.max(5, pct)) / 100 : DEFAULTS.opacity,
    };
  }

  // ── Изображения ───────────────────────────────────────────────────────────

  /** Наложить знак на изображение в памяти. Формат результата — как у исходного буфера (jpeg/png/webp). */
  async applyToBuffer(input: Buffer, opts?: WatermarkOptions): Promise<Buffer> {
    const o = opts ?? (await this.options());
    if (!o.enabled) return input;
    const meta = await sharp(input).metadata();
    const { data, info } = await sharp(input).rotate().toBuffer({ resolveWithObject: true });
    const out = sharp(data).composite([{ input: watermarkSvg(info.width, info.height, o) }]);
    if (meta.format === 'png') return out.png().toBuffer();
    if (meta.format === 'webp') return out.webp({ quality: 88 }).toBuffer();
    return out.jpeg({ quality: 88, mozjpeg: true }).toBuffer();
  }

  /**
   * Наложить знак на файл. dest — куда записать (по умолчанию поверх исходного).
   * GIF сохраняется как PNG (анимация не поддерживается). Возвращает путь результата и
   * признак, был ли знак нанесён (false — водяной знак выключен в настройках).
   */
  async applyToFile(src: string, dest = src, opts?: WatermarkOptions): Promise<{ path: string; applied: boolean }> {
    const o = opts ?? (await this.options());
    if (!o.enabled) return { path: src, applied: false };
    let ext = extname(dest).toLowerCase();
    if (ext === '.gif') {
      dest = dest.slice(0, dest.length - ext.length) + '.png';
      ext = '.png';
    }
    const { data, info } = await sharp(src).rotate().toBuffer({ resolveWithObject: true });
    const img = sharp(data).composite([{ input: watermarkSvg(info.width, info.height, o) }]);
    // Метаданные (в т.ч. GPS) не переносятся
    const buf =
      ext === '.png' ? await img.png().toBuffer()
        : ext === '.webp' ? await img.webp({ quality: 88 }).toBuffer()
          : await img.jpeg({ quality: 88, mozjpeg: true }).toBuffer();
    // Исходник (если dest другой) удаляет вызывающий код — он решает, нужен ли он ещё
    writeFileSync(dest, buf);
    return { path: dest, applied: true };
  }

  /** Фото объявления, только что загруженное (url ещё нигде не показан): знак — в тот же файл. */
  async processListingImage(url: string): Promise<{ url: string; watermark: 'done' | 'none' }> {
    const abs = join(process.cwd(), url.replace(/^\//, ''));
    try {
      const res = await this.applyToFile(abs);
      if (!res.applied) return { url, watermark: 'none' };
      if (res.path !== abs) unlinkSync(abs);
      return { url: url.slice(0, url.lastIndexOf('/') + 1) + res.path.slice(res.path.lastIndexOf('/') + 1), watermark: 'done' };
    } catch (e) {
      this.log.warn(`Watermark failed for ${url}: ${(e as Error).message}`);
      return { url, watermark: 'none' };
    }
  }

  // ── Видео ─────────────────────────────────────────────────────────────────

  /** Запустить фоновую обработку видео со статусом pending (по одному, чтобы не грузить CPU). */
  kickVideos() {
    if (this.videoRunning) {
      this.videoAgain = true;
      return;
    }
    this.videoRunning = true;
    this.videoChain = this.drainVideos()
      .catch((e) => this.log.warn(`Video watermark queue failed: ${(e as Error).message}`))
      .finally(() => {
        this.videoRunning = false;
        if (this.videoAgain) {
          this.videoAgain = false;
          this.kickVideos();
        }
      });
  }

  /** Для тестов и скриптов: дождаться окончания текущей очереди. */
  idle() {
    return this.videoChain;
  }

  private async drainVideos() {
    for (;;) {
      const row = await this.prisma.listingImage.findFirst({
        where: { type: 'video', watermark: 'pending' },
        orderBy: { id: 'asc' },
      });
      if (!row) return;
      const abs = join(process.cwd(), row.url.replace(/^\//, ''));
      try {
        if (!existsSync(abs)) {
          await this.prisma.listingImage.update({ where: { id: row.id }, data: { watermark: 'failed' } });
          continue;
        }
        const out = abs.slice(0, abs.length - extname(abs).length) + '-w.mp4';
        await this.watermarkVideo(abs, out);
        const url = row.url.slice(0, row.url.lastIndexOf('/') + 1) + out.slice(out.lastIndexOf('/') + 1);
        const updated = await this.prisma.listingImage.updateMany({
          where: { id: row.id, url: row.url },
          data: { url, watermark: 'done' },
        });
        // Видео удалили или заменили, пока шла обработка, — результат не нужен
        if (updated.count === 0) unlinkSync(out);
        else unlinkSync(abs);
      } catch (e) {
        const tries = row.plateBlurTries + 1;
        this.log.warn(`Video watermark failed for ${row.url} (try ${tries}): ${(e as Error).message}`);
        // Счётчик попыток видео хранится в plateBlurTries: размытие номеров к видео не применяется
        await this.prisma.listingImage.update({
          where: { id: row.id },
          data: { plateBlurTries: tries, watermark: tries >= VIDEO_MAX_TRIES ? 'failed' : 'pending' },
        });
        if (tries < VIDEO_MAX_TRIES && /ENOENT/.test((e as Error).message)) return; // нет ffmpeg — ждём следующего цикла
      }
    }
  }

  /** ffmpeg: сетка-надпись (PNG того же размера, что и кадр) поверх видео, H.264 + AAC, faststart. */
  async watermarkVideo(src: string, dest: string, opts?: WatermarkOptions) {
    const o = opts ?? (await this.options());
    const { width, height } = await this.probe(src);
    // libx264 + yuv420p требуют чётных размеров
    const w = width - (width % 2);
    const h = height - (height % 2);
    const overlay = dest + '.wm.png';
    await sharp({ create: { width: w, height: h, channels: 4, background: { r: 0, g: 0, b: 0, alpha: 0 } } })
      .composite([{ input: watermarkSvg(w, h, o) }])
      .png()
      .toFile(overlay);
    try {
      await run('ffmpeg', [
        '-y', '-v', 'error',
        '-i', src,
        '-i', overlay,
        '-filter_complex', `[0:v]scale=${w}:${h},setsar=1[b];[b][1:v]overlay=0:0,format=yuv420p[v]`,
        '-map', '[v]', '-map', '0:a?',
        '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '23',
        '-c:a', 'aac', '-b:a', '128k',
        '-movflags', '+faststart',
        '-map_metadata', '-1',
        dest,
      ]);
    } catch (e) {
      if (existsSync(dest)) unlinkSync(dest);
      throw e;
    } finally {
      if (existsSync(overlay)) unlinkSync(overlay);
    }
  }

  /** Размер кадра с учётом поворота (видео с телефона часто записано «боком» с флагом rotate). */
  private async probe(src: string): Promise<{ width: number; height: number }> {
    const out = await run('ffprobe', [
      '-v', 'error', '-select_streams', 'v:0',
      '-show_entries', 'stream=width,height:stream_tags=rotate:stream_side_data=rotation',
      '-of', 'json', src,
    ]);
    const s = JSON.parse(out)?.streams?.[0];
    if (!s?.width || !s?.height) throw new Error('no video stream');
    const rotation = Number(s.tags?.rotate ?? s.side_data_list?.find((d: any) => d.rotation !== undefined)?.rotation ?? 0);
    const swap = Math.abs(rotation) % 180 === 90;
    return swap ? { width: s.height, height: s.width } : { width: s.width, height: s.height };
  }
}

function run(cmd: string, args: string[]): Promise<string> {
  return new Promise((resolve, reject) => {
    execFile(cmd, args, { timeout: VIDEO_TIMEOUT_MS, maxBuffer: 10 * 1024 * 1024 }, (err, stdout, stderr) => {
      if (err) reject(new Error(`${cmd}: ${(err as NodeJS.ErrnoException).code === 'ENOENT' ? 'ENOENT (not installed)' : stderr?.toString().slice(-500) || err.message}`));
      else resolve(stdout.toString());
    });
  });
}
