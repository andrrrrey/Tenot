import { Injectable, UnauthorizedException } from '@nestjs/common';
import { PassportStrategy } from '@nestjs/passport';
import { ExtractJwt, Strategy } from 'passport-jwt';
import { ConfigService } from '@nestjs/config';
import { PrismaService } from '../prisma/prisma.service';
import { AccountBlockedException } from '../moderation/moderation.util';

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(config: ConfigService, private prisma: PrismaService) {
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      secretOrKey: config.get<string>('JWT_SECRET'),
    });
  }

  async validate(payload: { sub: number }) {
    const user = await this.prisma.user.findUnique({
      where: { id: payload.sub },
      select: { id: true, role: true, isBlocked: true, blockReason: true, isPartner: true },
    });
    if (!user) throw new UnauthorizedException();
    // Черный список: доступ закрывается сразу, не дожидаясь истечения токена
    if (user.isBlocked) throw new AccountBlockedException(user.blockReason);
    return { userId: user.id, role: user.role, isPartner: user.isPartner };
  }
}
