import { Injectable, UnauthorizedException, ConflictException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcryptjs';
import { PrismaService } from '../prisma/prisma.service';
import { RegisterDto } from './dto.register';
import { AccountBlockedException, phoneKey } from '../moderation/moderation.util';

@Injectable()
export class AuthService {
  constructor(private prisma: PrismaService, private jwt: JwtService) {}

  async register(dto: RegisterDto, ip?: string) {
    const exists = await this.prisma.user.findUnique({ where: { email: dto.email } });
    if (exists) throw new ConflictException('Email already in use');

    const hash = await bcrypt.hash(dto.password, 10);
    const user = await this.prisma.user.create({
      data: { email: dto.email, password: hash, role: 'USER', lastIp: ip ?? null },
      select: { id: true, role: true, email: true },
    });

    return this.sign(user.id, user.role);
  }

  async login(email: string, password: string, ip?: string) {
    const user = await this.prisma.user.findUnique({ where: { email } });
    if (!user || !user.password) throw new UnauthorizedException();

    const ok = await bcrypt.compare(password, user.password);
    if (!ok) throw new UnauthorizedException();
    if (user.isBlocked) throw new AccountBlockedException(user.blockReason);

    await this.touch(user.id, ip);
    return this.sign(user.id, user.role);
  }

  /** Вход по подтверждённому номеру (79XXXXXXXXX); создаёт пользователя при первом входе. */
  async loginByPhone(phone: string, ip?: string) {
    await this.assertPhoneNotBlocked(phone);
    const user = await this.prisma.user.upsert({
      where: { authPhone: phone },
      update: { lastIp: ip ?? undefined },
      create: { authPhone: phone, phone: `+${phone}`, role: 'USER', lastIp: ip ?? null },
      select: { id: true, role: true },
    });
    return this.sign(user.id, user.role);
  }

  /**
   * Черный список по телефону: с номера заблокированного аккаунта нельзя войти
   * и зарегистрироваться заново. Проверяется и до отправки SMS-кода.
   */
  async assertPhoneNotBlocked(rawPhone: string) {
    const key = phoneKey(rawPhone);
    if (!key) return;
    const blocked = await this.prisma.user.findFirst({
      where: { isBlocked: true, OR: [{ blockedPhone: key }, { authPhone: key }] },
      select: { blockReason: true },
    });
    if (blocked) throw new AccountBlockedException(blocked.blockReason);
  }

  private async touch(userId: number, ip?: string) {
    if (!ip) return;
    await this.prisma.user.update({ where: { id: userId }, data: { lastIp: ip } }).catch(() => undefined);
  }

  private sign(userId: number, role: string) {
    return { access_token: this.jwt.sign({ sub: userId, role }) };
  }
}
