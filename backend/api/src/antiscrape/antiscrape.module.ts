import { Global, Module } from '@nestjs/common';
import { CaptchaController } from './captcha.controller';
import { CardLimitGuard } from './card-limit.guard';
import { CardLimitService } from './card-limit.service';

@Global()
@Module({
  controllers: [CaptchaController],
  providers: [CardLimitService, CardLimitGuard],
  exports: [CardLimitService, CardLimitGuard],
})
export class AntiscrapeModule {}
