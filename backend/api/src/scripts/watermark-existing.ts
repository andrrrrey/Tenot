/**
 * Разовый скрипт: водяной знак на медиа объявлений, загруженные до появления водяных знаков (п. 2.15).
 *
 * Запуск на сервере (перед этим — резервная копия папки uploads):
 *   docker compose exec api node dist/scripts/watermark-existing.js
 *   docker compose exec api node dist/scripts/watermark-existing.js --dry-run   # только посчитать
 *
 * Обрабатывает фото и видео объявлений (ListingImage.watermark = 'none'), кадры 360°, панорамы
 * салона, панорамы комнат и планы туров. Результат пишется в новый файл `<имя>-w.<ext>`
 * (nginx отдаёт /uploads с кэшем immutable — старый url в браузерах не обновился бы), url в БД
 * обновляется, старый файл удаляется. Повторный запуск безопасен: уже обработанное пропускается.
 */
import { Module } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import { existsSync, unlinkSync } from 'fs';
import { extname, join } from 'path';
import { PrismaModule } from '../prisma/prisma.module';
import { PrismaService } from '../prisma/prisma.service';
import { SettingsModule } from '../settings/settings.module';
import { WatermarkOptions, WatermarkService } from '../listings/watermark.service';

@Module({ imports: [PrismaModule, SettingsModule], providers: [WatermarkService] })
class WatermarkScriptModule {}

const DONE_RE = /-w\.[a-z0-9]+$/i;
const abs = (url: string) => join(process.cwd(), url.replace(/^\//, ''));
const markedUrl = (url: string, ext?: string) => {
  const e = extname(url);
  return url.slice(0, url.length - e.length) + '-w' + (ext ?? (e.toLowerCase() === '.gif' ? '.png' : e));
};

async function main() {
  const dryRun = process.argv.includes('--dry-run');
  const app = await NestFactory.createApplicationContext(WatermarkScriptModule, { logger: ['error', 'warn'] });
  const prisma = app.get(PrismaService);
  const wm = app.get(WatermarkService);
  const opts: WatermarkOptions = { ...(await wm.options()), enabled: true };
  const stats = { images: 0, videos: 0, spinFrames: 0, panoramas: 0, plans: 0, missing: 0, failed: 0 };

  /** Обработать один файл изображения; возвращает новый url или null (нет файла / ошибка). */
  const image = async (url: string): Promise<string | null> => {
    if (DONE_RE.test(url)) return url;
    if (!existsSync(abs(url))) {
      stats.missing++;
      return null;
    }
    const next = markedUrl(url);
    if (dryRun) return next;
    try {
      await wm.applyToFile(abs(url), abs(next), opts);
      return next;
    } catch (e) {
      stats.failed++;
      console.warn(`  ! ${url}: ${(e as Error).message}`);
      return null;
    }
  };
  const remove = (url: string) => {
    if (!dryRun && existsSync(abs(url))) unlinkSync(abs(url));
  };

  // 1. Фото и видео объявлений
  const media = await prisma.listingImage.findMany({ where: { watermark: 'none' }, orderBy: { id: 'asc' } });
  console.log(`Фото и видео объявлений: ${media.length}`);
  for (const row of media) {
    if (row.type === 'video') {
      if (!existsSync(abs(row.url))) {
        stats.missing++;
        continue;
      }
      const next = markedUrl(row.url, '.mp4');
      if (!dryRun) {
        try {
          await wm.watermarkVideo(abs(row.url), abs(next), opts);
        } catch (e) {
          stats.failed++;
          console.warn(`  ! ${row.url}: ${(e as Error).message}`);
          continue;
        }
        await prisma.listingImage.update({ where: { id: row.id }, data: { url: next, watermark: 'done' } });
        remove(row.url);
      }
      stats.videos++;
      continue;
    }
    const next = await image(row.url);
    if (!next) continue;
    if (!dryRun) {
      await prisma.listingImage.update({ where: { id: row.id }, data: { url: next, watermark: 'done' } });
      if (next !== row.url) remove(row.url);
    }
    stats.images++;
  }

  // 2. 360°: кадры вращения и панорамы салона
  const sets = await prisma.listing360.findMany({ orderBy: { id: 'asc' } });
  console.log(`Наборов 360°: ${sets.length}`);
  for (const row of sets) {
    const pending = row.frames.filter((f) => !DONE_RE.test(f));
    const previewTodo = row.previewUrl && !DONE_RE.test(row.previewUrl) && !row.frames.includes(row.previewUrl);
    if (!pending.length && !previewTodo) continue;
    const frames: string[] = [];
    let ok = true;
    for (const f of row.frames) {
      const next = await image(f);
      if (!next) {
        ok = false;
        break;
      }
      frames.push(next);
    }
    if (!ok) continue; // набор целиком или никак — иначе вращение «мигает»
    let previewUrl = row.previewUrl;
    if (row.frames.includes(row.previewUrl)) previewUrl = frames[row.frames.indexOf(row.previewUrl)];
    else if (previewTodo) previewUrl = (await image(row.previewUrl)) ?? row.previewUrl;
    if (!dryRun) {
      await prisma.listing360.update({ where: { id: row.id }, data: { frames, previewUrl } });
      row.frames.forEach((f, i) => frames[i] !== f && remove(f));
      if (previewUrl !== row.previewUrl) remove(row.previewUrl);
    }
    if (row.kind === 'spin') stats.spinFrames += pending.length;
    else stats.panoramas++;
  }

  // 3. Туры недвижимости: планы и панорамы комнат
  const plans = await prisma.listingPlan.findMany({ orderBy: { id: 'asc' } });
  for (const row of plans) {
    if (DONE_RE.test(row.url)) continue;
    const next = await image(row.url);
    if (!next) continue;
    if (!dryRun) {
      await prisma.listingPlan.update({ where: { id: row.id }, data: { url: next } });
      remove(row.url);
    }
    stats.plans++;
  }
  const rooms = await prisma.listingRoom.findMany({ where: { NOT: { panoramaUrl: null } }, orderBy: { id: 'asc' } });
  for (const row of rooms) {
    if (!row.panoramaUrl || DONE_RE.test(row.panoramaUrl)) continue;
    const pano = await image(row.panoramaUrl);
    if (!pano) continue;
    const preview = row.previewUrl ? (await image(row.previewUrl)) ?? row.previewUrl : null;
    if (!dryRun) {
      await prisma.listingRoom.update({ where: { id: row.id }, data: { panoramaUrl: pano, previewUrl: preview } });
      remove(row.panoramaUrl);
      if (row.previewUrl && preview !== row.previewUrl) remove(row.previewUrl);
    }
    stats.panoramas++;
  }

  console.log(`${dryRun ? '[dry-run] будет обработано' : 'Готово'}:`, stats);
  await app.close();
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
