import { BadRequestException, Injectable, NotFoundException } from '@nestjs/common';
import { ReviewStatus } from '@prisma/client';
import { PrismaService } from '../prisma/prisma.service';
import { ipMask, phoneKey } from '../moderation/moderation.util';

const LISTING_INCLUDE = {
  category: { include: { parent: true } },
  user: { select: { id: true, email: true, name: true } },
  images: true,
  _count: { select: { favorites: true } },
} as const;

const ADMIN_USER_SELECT = {
  id: true, email: true, phone: true, authPhone: true, name: true, role: true, createdAt: true,
  accountType: true, legalProfile: { select: { name: true, inn: true } },
  isBlocked: true, blockReason: true, blockedAt: true, blockedPhone: true, blockedIpMask: true,
  isPartner: true, isVerifiedSeller: true,
} as const;

@Injectable()
export class AdminService {
  constructor(private prisma: PrismaService) {}

  /** status: blocked — черный список, partners — белый список, verified — проверенные продавцы. */
  getUsers(status?: string) {
    const where =
      status === 'blocked' ? { isBlocked: true }
        : status === 'partners' ? { isPartner: true }
          : status === 'verified' ? { isVerifiedSeller: true }
            : {};
    return this.prisma.user.findMany({
      where,
      select: ADMIN_USER_SELECT,
      orderBy: { createdAt: 'desc' },
    });
  }

  // ── Черный и белый списки (п. 2.14) ───────────────────────────────────────

  /**
   * Блокировка: сохраняем ID, телефон и маску IP на момент блокировки,
   * снимаем активные объявления с публикации (вернутся при разблокировке).
   */
  async blockUser(id: number, reason: string | undefined, actorId: number) {
    const user = await this.prisma.user.findUnique({
      where: { id },
      select: { id: true, role: true, phone: true, authPhone: true, lastIp: true },
    });
    if (!user) throw new NotFoundException('Пользователь не найден');
    if (user.id === actorId) throw new BadRequestException('Нельзя заблокировать самого себя');
    if (user.role === 'ADMIN') throw new BadRequestException('Сначала снимите роль администратора');
    const text = (reason ?? '').trim().slice(0, 500);
    if (!text) throw new BadRequestException('Укажите причину блокировки');

    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id },
        data: {
          isBlocked: true,
          blockReason: text,
          blockedAt: new Date(),
          blockedPhone: phoneKey(user.authPhone ?? user.phone),
          blockedIpMask: ipMask(user.lastIp),
          isPartner: false,
          isVerifiedSeller: false,
        },
      }),
      this.prisma.listing.updateMany({
        where: { userId: id, isActive: true },
        data: { isActive: false, hiddenByBlock: true },
      }),
    ]);
    return this.prisma.user.findUnique({ where: { id }, select: ADMIN_USER_SELECT });
  }

  async unblockUser(id: number) {
    const user = await this.prisma.user.findUnique({ where: { id }, select: { id: true } });
    if (!user) throw new NotFoundException('Пользователь не найден');
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id },
        data: { isBlocked: false, blockReason: null, blockedAt: null, blockedPhone: null, blockedIpMask: null },
      }),
      this.prisma.listing.updateMany({
        where: { userId: id, hiddenByBlock: true },
        data: { isActive: true, hiddenByBlock: false },
      }),
    ]);
    return this.prisma.user.findUnique({ where: { id }, select: ADMIN_USER_SELECT });
  }

  /** Белый список (партнёр) и статус «Проверенный продавец». */
  async setUserFlags(id: number, flags: { isPartner?: unknown; isVerifiedSeller?: unknown }) {
    const user = await this.prisma.user.findUnique({ where: { id }, select: { isBlocked: true } });
    if (!user) throw new NotFoundException('Пользователь не найден');
    const data: { isPartner?: boolean; isVerifiedSeller?: boolean } = {};
    if (typeof flags.isPartner === 'boolean') data.isPartner = flags.isPartner;
    if (typeof flags.isVerifiedSeller === 'boolean') data.isVerifiedSeller = flags.isVerifiedSeller;
    if (user.isBlocked && (data.isPartner || data.isVerifiedSeller)) {
      throw new BadRequestException('Пользователь заблокирован');
    }
    return this.prisma.user.update({ where: { id }, data, select: ADMIN_USER_SELECT });
  }

  /** Полные реквизиты пользователя — для админки и будущих счетов. */
  getUserLegal(id: number) {
    return this.prisma.legalProfile.findUnique({ where: { userId: id } });
  }

  setUserRole(id: number, role: 'USER' | 'ADMIN') {
    return this.prisma.user.update({
      where: { id },
      data: { role },
      select: { id: true, email: true, role: true, createdAt: true },
    });
  }

  async getListings(filters?: {
    search?: string;
    categoryId?: number;
    userId?: number;
    isActive?: boolean;
  }) {
    const where: any = {};

    if (filters?.search) {
      where.OR = [
        { title: { contains: filters.search, mode: 'insensitive' } },
        { description: { contains: filters.search, mode: 'insensitive' } },
      ];
    }

    if (filters?.categoryId) {
      const category = await this.prisma.category.findUnique({
        where: { id: filters.categoryId },
        include: { children: true },
      });
      if (category && category.children && category.children.length > 0) {
        where.categoryId = { in: [category.id, ...category.children.map((c) => c.id)] };
      } else {
        where.categoryId = filters.categoryId;
      }
    }

    if (filters?.userId) {
      where.userId = filters.userId;
    }

    if (filters?.isActive !== undefined) {
      where.isActive = filters.isActive;
    }

    return this.prisma.listing.findMany({
      where,
      include: LISTING_INCLUDE,
      orderBy: { createdAt: 'desc' },
    });
  }

  toggleListing(id: number, isActive: boolean) {
    return this.prisma.listing.update({
      where: { id },
      data: { isActive, hiddenByBlock: false },
      include: LISTING_INCLUDE,
    });
  }

  async changeListingOwner(id: number, userId: number) {
    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) throw new NotFoundException('Пользователь не найден');

    return this.prisma.listing.update({
      where: { id },
      data: { userId },
      include: LISTING_INCLUDE,
    });
  }

  async bulkChangeOwner(listingIds: number[], userId: number) {
    if (!Array.isArray(listingIds) || listingIds.length === 0) {
      throw new BadRequestException('Не выбрано ни одного объявления');
    }

    const user = await this.prisma.user.findUnique({ where: { id: userId } });
    if (!user) throw new NotFoundException('Пользователь не найден');

    const result = await this.prisma.listing.updateMany({
      where: { id: { in: listingIds } },
      data: { userId },
    });

    return { count: result.count };
  }

  async getStats() {
    const [users, listings, chats, messages, reviews, pendingReviews] = await Promise.all([
      this.prisma.user.count(),
      this.prisma.listing.count(),
      this.prisma.chat.count(),
      this.prisma.message.count(),
      this.prisma.review.count(),
      this.prisma.review.count({ where: { status: 'PENDING' } }),
    ]);
    return { users, listings, chats, messages, reviews, pendingReviews };
  }

  getReviews(status?: ReviewStatus) {
    const where: any = {};
    if (status) where.status = status;

    return this.prisma.review.findMany({
      where,
      include: {
        author: { select: { id: true, email: true, name: true, avatarUrl: true } },
        target: { select: { id: true, email: true, name: true } },
        listing: { select: { id: true, title: true } },
      },
      orderBy: { createdAt: 'desc' },
    });
  }

  approveReview(id: number) {
    return this.prisma.review.update({
      where: { id },
      data: { status: 'APPROVED' },
    });
  }

  rejectReview(id: number) {
    return this.prisma.review.update({
      where: { id },
      data: { status: 'REJECTED' },
    });
  }
}
