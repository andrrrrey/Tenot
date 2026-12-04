import { Module } from '@nestjs/common';
import { TranslationService } from './translation.service';
import { ListingTranslationService } from './listing-translation.service';
import { CategoryTranslationService } from './category-translation.service';
import { TranslationController } from './translation.controller';

@Module({
  controllers: [TranslationController],
  providers: [TranslationService, ListingTranslationService, CategoryTranslationService],
  exports: [TranslationService],
})
export class TranslationModule {}
