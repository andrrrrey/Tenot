import { Injectable, NotFoundException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { UpdateProfileDto } from './dto.update-profile';
import { PUBLIC_LEGAL_SELECT } from './legal/legal.service';

const PROFILE_SELECT = {
  id: true, email: true, name: true, phone: true, avatarUrl: true, role: true, locale: true,
  createdAt: true, cityId: true, city: true, isVerifiedSeller: true, ...PUBLIC_LEGAL_SELECT,
} as const;

@Injectable()
export class UsersService {
  constructor(private prisma: PrismaService) {}

  async getProfile(userId: number) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: PROFILE_SELECT,
    });
    if (!user) throw new NotFoundException('User not found');
    return user;
  }

  async updateProfile(userId: number, data: UpdateProfileDto) {
    return this.prisma.user.update({
      where: { id: userId },
      data: {
        name: data.name,
        phone: data.phone === '' ? null : data.phone,
        cityId: data.cityId,
        locale: data.locale,
      },
      select: PROFILE_SELECT,
    });
  }

  async updateAvatar(userId: number, avatarUrl: string) {
    return this.prisma.user.update({
      where: { id: userId },
      data: { avatarUrl },
      select: PROFILE_SELECT,
    });
  }

  async getPublicProfile(userId: number) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true, name: true, phone: true, avatarUrl: true, createdAt: true, cityId: true, city: true,
        isVerifiedSeller: true, isBlocked: true, ...PUBLIC_LEGAL_SELECT,
      },
    });
    // Профиль заблокированного пользователя не показываем
    if (!user || user.isBlocked) throw new NotFoundException('User not found');
    const { isBlocked: _blocked, ...profile } = user;
    return profile;
  }
}
