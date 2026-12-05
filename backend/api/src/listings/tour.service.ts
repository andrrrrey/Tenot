import { BadRequestException, ConflictException, Injectable, NotFoundException } from '@nestjs/common';
import { mkdirSync } from 'fs';
import { join } from 'path';
import sharp = require('sharp');
import { PrismaService } from '../prisma/prisma.service';
import { removeMediaFolder, SPIN_ROOT_DIR } from './media360.paths';
import { Media360Service } from './media360.service';
import { PanoramaStitchService } from './panorama-stitch.service';
import { isRealEstateCategory, refreshHasTour, StitchTarget } from './tour.util';
import { WatermarkService } from './watermark.service';

export const TOUR_MAX_PLANS = 5;
export const TOUR_MAX_ROOMS = 30;
export const TOUR_PLAN_MAX_SIZE = 10 * 1024 * 1024;
// Не больше лимита nginx (client_max_body_size 25M)
export const TOUR_PANORAMA_MAX_SIZE = 25 * 1024 * 1024;
const PLAN_MAX_SIDE = 2560;
const PANO_MAX_W = 8192;
/** Допуск соотношения сторон equirect-панорамы 2:1 (±3 %). */
const PANO_RATIO_TOLERANCE = 0.06;
const NAME_MAX = 60;

const PLAN_SELECT = { id: true, url: true, width: true, height: true, title: true, order: true } as const;
const ROOM_SELECT = {
  id: true, planId: true, name: true, x: true, y: true, panoramaUrl: true, previewUrl: true,
  width: true, height: true, source: true, status: true, error: true, order: true,
} as const;
const ORDER = [{ order: 'asc' as const }, { id: 'asc' as const }];

type RoomInput = { name?: unknown; planId?: unknown; x?: unknown; y?: unknown; order?: unknown };

/**
 * 360°-тур по недвижимости: планы помещения (этажи) и комнаты-панорамы с точками на плане.
 * Панорама комнаты — готовый equirectangular-файл 2:1 или склейка снимков из приложения
 * (та же очередь Hugin, что и для салона авто).
 */
@Injectable()
export class TourService {
  constructor(
    private prisma: PrismaService,
    private media360: Media360Service,
    private stitch: PanoramaStitchService,
    private watermark: WatermarkService,
  ) {}

  /** Публично — только готовые комнаты; владельцу — все (со статусом склейки и ошибками). */
  async getTour(listingId: number, viewerId?: number) {
    const listing = await this.prisma.listing.findUnique({ where: { id: listingId }, select: { userId: true } });
    if (!listing) throw new NotFoundException('Listing not found');
    const owner = viewerId !== undefined && listing.userId === viewerId;
    const [plans, rooms] = await Promise.all([
      this.prisma.listingPlan.findMany({ where: { listingId }, select: PLAN_SELECT, orderBy: ORDER }),
      this.prisma.listingRoom.findMany({
        where: { listingId, ...(owner ? {} : { status: 'ready' }) },
        select: ROOM_SELECT,
        orderBy: ORDER,
      }),
    ]);
    return { plans, rooms, editable: owner };
  }

  // ── Планы ────────────────────────────────────────────────────────────────

  async addPlan(listingId: number, userId: number, file: Express.Multer.File | undefined, title?: unknown) {
    await this.assertEditable(listingId, userId);
    if (!file) throw new BadRequestException('Нет файла плана');
    if ((await this.prisma.listingPlan.count({ where: { listingId } })) >= TOUR_MAX_PLANS) {
      throw new BadRequestException(`Не больше ${TOUR_MAX_PLANS} планов`);
    }
    const folder = `${listingId}/plan-${Date.now()}`;
    const dest = join(SPIN_ROOT_DIR, folder);
    mkdirSync(dest, { recursive: true });
    let info: sharp.OutputInfo;
    try {
      // Планы часто PNG с прозрачностью — подложка белая
      const plan = await sharp(file.buffer)
        .rotate()
        .resize(PLAN_MAX_SIDE, PLAN_MAX_SIDE, { fit: 'inside', withoutEnlargement: true })
        .flatten({ background: '#ffffff' })
        .jpeg({ quality: 88 })
        .toBuffer();
      info = await sharp(await this.watermark.applyToBuffer(plan)).toFile(join(dest, 'plan.jpg'));
    } catch {
      removeMediaFolder([`/uploads/listings/360/${folder}/plan.jpg`]);
      throw new BadRequestException('Не удалось прочитать изображение плана');
    }
    const order = await this.nextOrder('plan', listingId);
    return this.prisma.listingPlan.create({
      data: {
        listingId,
        url: `/uploads/listings/360/${folder}/plan.jpg`,
        width: info.width,
        height: info.height,
        title: cleanTitle(title),
        order,
      },
      select: PLAN_SELECT,
    });
  }

  async updatePlan(listingId: number, userId: number, planId: number, body: { title?: unknown; order?: unknown }) {
    await this.assertEditable(listingId, userId);
    await this.findPlan(listingId, planId);
    return this.prisma.listingPlan.update({
      where: { id: planId },
      data: {
        ...(body.title !== undefined ? { title: cleanTitle(body.title) } : {}),
        ...(body.order !== undefined ? { order: toOrder(body.order) } : {}),
      },
      select: PLAN_SELECT,
    });
  }

  async deletePlan(listingId: number, userId: number, planId: number) {
    await this.assertEditable(listingId, userId);
    const plan = await this.findPlan(listingId, planId);
    // Комнаты остаются (лентой без плана), точки на удалённом плане теряют смысл
    await this.prisma.$transaction([
      this.prisma.listingRoom.updateMany({ where: { planId }, data: { planId: null, x: null, y: null } }),
      this.prisma.listingPlan.delete({ where: { id: planId } }),
    ]);
    removeMediaFolder([plan.url]);
    return { deleted: true };
  }

  // ── Комнаты ──────────────────────────────────────────────────────────────

  async createRoom(listingId: number, userId: number, body: RoomInput, file?: Express.Multer.File) {
    await this.assertEditable(listingId, userId);
    if ((await this.prisma.listingRoom.count({ where: { listingId } })) >= TOUR_MAX_ROOMS) {
      throw new BadRequestException(`Не больше ${TOUR_MAX_ROOMS} комнат`);
    }
    const name = cleanName(body.name);
    if (!name) throw new BadRequestException('Укажите название комнаты');
    const position = await this.position(listingId, body, null);
    const panorama = file ? await this.savePanorama(listingId, file) : null;
    const room = await this.prisma.listingRoom.create({
      data: {
        listingId,
        name,
        ...position,
        order: await this.nextOrder('room', listingId),
        ...(panorama ? { ...panorama, source: 'upload', status: 'ready' } : { status: 'empty' }),
      },
      select: ROOM_SELECT,
    });
    if (panorama) await refreshHasTour(this.prisma, listingId);
    return room;
  }

  async updateRoom(listingId: number, userId: number, roomId: number, body: RoomInput) {
    await this.assertEditable(listingId, userId);
    const room = await this.findRoom(listingId, roomId);
    const data: Record<string, unknown> = await this.position(listingId, body, room.planId);
    if (body.name !== undefined) {
      const name = cleanName(body.name);
      if (!name) throw new BadRequestException('Укажите название комнаты');
      data.name = name;
    }
    if (body.order !== undefined) data.order = toOrder(body.order);
    return this.prisma.listingRoom.update({ where: { id: roomId }, data, select: ROOM_SELECT });
  }

  /** Заменить панораму комнаты готовым файлом. */
  async setRoomPanorama(listingId: number, userId: number, roomId: number, file?: Express.Multer.File) {
    await this.assertEditable(listingId, userId);
    const room = await this.findRoom(listingId, roomId);
    if (!file) throw new BadRequestException('Нет файла панорамы');
    if (room.status === 'processing') throw new ConflictException('Панорама ещё склеивается, подождите пару минут');
    const panorama = await this.savePanorama(listingId, file);
    const updated = await this.prisma.listingRoom.update({
      where: { id: roomId },
      data: { ...panorama, source: 'upload', status: 'ready', error: null },
      select: ROOM_SELECT,
    });
    if (room.panoramaUrl) removeMediaFolder([room.panoramaUrl]);
    await refreshHasTour(this.prisma, listingId);
    return updated;
  }

  /**
   * Склейка панорамы комнаты из снимков приложения. Снимки загружаются партиями тем же
   * маршрутом, что и снимки салона (POST /listings/:id/360/interior/frames), затем — этот commit.
   */
  async commitRoom(listingId: number, userId: number, roomId: number, uploadId: string, shots: unknown, hfov: unknown) {
    await this.assertEditable(listingId, userId);
    const room = await this.findRoom(listingId, roomId);
    const target: StitchTarget = { kind: 'room', roomId };
    if (room.status === 'processing' && this.stitch.isBusy(listingId, target)) {
      throw new ConflictException('Панорама ещё склеивается, подождите пару минут');
    }
    const work = this.media360.prepareStitchWork(listingId, uploadId, shots, hfov, target);
    await this.prisma.listingRoom.update({ where: { id: roomId }, data: { status: 'processing', error: null } });
    this.stitch.enqueue(listingId, work, target);
    return { status: 'processing' };
  }

  async deleteRoom(listingId: number, userId: number, roomId: number) {
    await this.assertEditable(listingId, userId);
    const room = await this.findRoom(listingId, roomId);
    await this.prisma.listingRoom.delete({ where: { id: roomId } });
    if (room.panoramaUrl) removeMediaFolder([room.panoramaUrl]);
    const target: StitchTarget = { kind: 'room', roomId };
    if (!this.stitch.isBusy(listingId, target)) PanoramaStitchService.removeWorkDirs(listingId, target);
    await refreshHasTour(this.prisma, listingId);
    return { deleted: true };
  }

  // ── Вспомогательное ──────────────────────────────────────────────────────

  private async assertEditable(listingId: number, userId: number) {
    await this.media360.assertOwner(listingId, userId);
    const listing = await this.prisma.listing.findUnique({
      where: { id: listingId },
      select: { category: { select: { templateKey: true } } },
    });
    if (!isRealEstateCategory(listing?.category?.templateKey)) {
      throw new BadRequestException('План и панорамы комнат доступны только для объявлений из раздела «Недвижимость»');
    }
  }

  private async findPlan(listingId: number, planId: number) {
    const plan = await this.prisma.listingPlan.findFirst({ where: { id: planId, listingId } });
    if (!plan) throw new NotFoundException('План не найден');
    return plan;
  }

  private async findRoom(listingId: number, roomId: number) {
    const room = await this.prisma.listingRoom.findFirst({ where: { id: roomId, listingId } });
    if (!room) throw new NotFoundException('Комната не найдена');
    return room;
  }

  private async nextOrder(kind: 'plan' | 'room', listingId: number) {
    const agg =
      kind === 'plan'
        ? await this.prisma.listingPlan.aggregate({ where: { listingId }, _max: { order: true } })
        : await this.prisma.listingRoom.aggregate({ where: { listingId }, _max: { order: true } });
    return (agg._max.order ?? -1) + 1;
  }

  /**
   * План и точка на нём. planId=null (или пусто) — комната без плана, точка сбрасывается.
   * x/y — доли ширины/высоты плана 0..1; задаются вместе.
   */
  private async position(listingId: number, body: RoomInput, currentPlanId: number | null) {
    const out: { planId?: number | null; x?: number | null; y?: number | null } = {};
    if (body.planId !== undefined) {
      if (body.planId === null || body.planId === '' || body.planId === 'null') {
        Object.assign(out, { planId: null, x: null, y: null });
      } else {
        const planId = Number(body.planId);
        if (!Number.isInteger(planId)) throw new BadRequestException('Некорректный план');
        await this.findPlan(listingId, planId);
        out.planId = planId;
      }
    }
    const hasX = body.x !== undefined && body.x !== '' && body.x !== null;
    const hasY = body.y !== undefined && body.y !== '' && body.y !== null;
    if (hasX !== hasY) throw new BadRequestException('Координаты точки задаются вместе');
    if (hasX) {
      const planId = out.planId !== undefined ? out.planId : currentPlanId;
      if (planId === null) throw new BadRequestException('Точку можно поставить только на плане');
      const x = Number(body.x);
      const y = Number(body.y);
      if (!(x >= 0 && x <= 1 && y >= 0 && y <= 1)) throw new BadRequestException('Точка должна быть на плане');
      Object.assign(out, { x, y });
    }
    return out;
  }

  /** Готовая equirect-панорама 2:1 → pano.jpg (до 8192×4096) + preview.jpg 1200×600. */
  private async savePanorama(listingId: number, file: Express.Multer.File) {
    let meta: sharp.Metadata;
    try {
      meta = await sharp(file.buffer).metadata();
    } catch {
      throw new BadRequestException('Не удалось прочитать изображение панорамы');
    }
    // EXIF-ориентация 5–8 меняет ширину и высоту местами
    const swap = (meta.orientation ?? 1) >= 5;
    const w = (swap ? meta.height : meta.width) ?? 0;
    const h = (swap ? meta.width : meta.height) ?? 0;
    if (!w || !h || Math.abs(w / h - 2) > PANO_RATIO_TOLERANCE) {
      throw new BadRequestException(
        'Нужна сферическая панорама 360° с соотношением сторон 2:1 (например, 6000×3000). Такие снимают 360°-камеры и режим «Фотосфера».',
      );
    }
    const width = Math.min(w, PANO_MAX_W);
    const height = Math.round(width / 2);
    const folder = `${listingId}/tour-${Date.now()}`;
    const dest = join(SPIN_ROOT_DIR, folder);
    mkdirSync(dest, { recursive: true });
    const url = `/uploads/listings/360/${folder}/pano.jpg`;
    try {
      const base = sharp(file.buffer).rotate().resize(width, height, { fit: 'fill' });
      const buf = await this.watermark.applyToBuffer(await base.jpeg({ quality: 85, progressive: true }).toBuffer());
      await sharp(buf).toFile(join(dest, 'pano.jpg'));
      await sharp(buf)
        .extract({ left: Math.round(width / 4), top: Math.round(height / 4), width: Math.round(width / 2), height: Math.round(height / 2) })
        .resize(1200, 600)
        .jpeg({ quality: 78 })
        .toFile(join(dest, 'preview.jpg'));
    } catch {
      removeMediaFolder([url]);
      throw new BadRequestException('Не удалось обработать панораму');
    }
    return { panoramaUrl: url, previewUrl: `/uploads/listings/360/${folder}/preview.jpg`, width, height };
  }
}

function cleanName(v: unknown) {
  return typeof v === 'string' ? v.trim().replace(/\s+/g, ' ').slice(0, NAME_MAX) : '';
}
function cleanTitle(v: unknown) {
  const t = cleanName(v);
  return t || null;
}
function toOrder(v: unknown) {
  const n = Number(v);
  if (!Number.isInteger(n) || n < 0 || n > 1000) throw new BadRequestException('Некорректный порядок');
  return n;
}
