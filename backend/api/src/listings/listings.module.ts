import { Module } from '@nestjs/common';
import { ListingsController } from './listings.controller';
import { ListingsService } from './listings.service';
import { Media360Service } from './media360.service';
import { PanoramaStitchService } from './panorama-stitch.service';
import { PlateBlurService } from './plate-blur.service';
import { TourController } from './tour.controller';
import { TourService } from './tour.service';
import { WatermarkService } from './watermark.service';
import { CategoriesModule } from '../categories/categories.module';

@Module({
  imports: [CategoriesModule],
  controllers: [ListingsController, TourController],
  providers: [ListingsService, Media360Service, PanoramaStitchService, PlateBlurService, TourService, WatermarkService],
  exports: [WatermarkService],
})
export class ListingsModule {}
