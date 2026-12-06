import { CanActivate, ExecutionContext, Injectable } from '@nestjs/common';
import { clientIp } from '../auth/client-context';
import { CardLimitService } from './card-limit.service';

/**
 * Лимит просмотров карточек. Ставится на эндпоинт вместе с @OptionalAuth(), чтобы
 * партнёры (белый список) и администраторы распознавались и не ограничивались.
 */
@Injectable()
export class CardLimitGuard implements CanActivate {
  constructor(private limits: CardLimitService) {}

  async canActivate(context: ExecutionContext) {
    const req = context.switchToHttp().getRequest();
    const user = req.user as { role?: string; isPartner?: boolean } | undefined;
    if (user?.role === 'ADMIN' || user?.isPartner) return true;
    await this.limits.hit(clientIp(req));
    return true;
  }
}
