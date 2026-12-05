import { PrismaService } from '../prisma/prisma.service';

/** Что склеивает очередь: панорама салона (Listing360 kind=interior) или комната 360°-тура. */
export type StitchTarget = { kind: 'interior' } | { kind: 'room'; roomId: number };

export const INTERIOR_TARGET: StitchTarget = { kind: 'interior' };

export function sameTarget(a: StitchTarget, b: StitchTarget) {
  return a.kind === b.kind && (a.kind !== 'room' || a.roomId === (b as { roomId: number }).roomId);
}

/** Категории недвижимости: вся ветка шаблона REAL_ESTATE. */
export function isRealEstateCategory(templateKey: string | null | undefined) {
  return !!templateKey && (templateKey === 'root:REAL_ESTATE' || templateKey.startsWith('real_estate:'));
}

/** Listing.hasTour — есть ли хоть одна готовая комната (для фильтра «с 360°» и бейджа). */
export async function refreshHasTour(prisma: PrismaService, listingId: number) {
  const ready = await prisma.listingRoom.count({ where: { listingId, status: 'ready' } });
  await prisma.listing.updateMany({ where: { id: listingId }, data: { hasTour: ready > 0 } });
}
