import { Body, Controller, Delete, Get, Param, ParseIntPipe, Patch, Post, Req, UploadedFile, UseInterceptors } from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { memoryStorage } from 'multer';
import { OptionalAuth, Public } from '../auth/public.decorator';
import { Roles } from '../auth/roles.decorator';
import { assertUploadId } from './media360.service';
import { TOUR_PANORAMA_MAX_SIZE, TOUR_PLAN_MAX_SIZE, TourService } from './tour.service';

const imageFilter = (_req: any, file: Express.Multer.File, cb: any) => {
  if (/^image\/(jpeg|jpg|png|webp)$/.test(file.mimetype)) cb(null, true);
  else cb(new Error('Допустимы изображения JPEG, PNG или WebP'), false);
};
const upload = (field: string, fileSize: number) =>
  FileInterceptor(field, { storage: memoryStorage(), fileFilter: imageFilter, limits: { files: 1, fileSize } });

/** 360°-тур по недвижимости: планы и комнаты-панорамы (см. TourService). */
@Controller('listings/:id/tour')
export class TourController {
  constructor(private tour: TourService) {}

  @Public()
  @OptionalAuth()
  @Get()
  get(@Req() req: any, @Param('id', ParseIntPipe) id: number) {
    return this.tour.getTour(id, req.user?.userId);
  }

  @Roles('USER', 'ADMIN')
  @Post('plans')
  @UseInterceptors(upload('file', TOUR_PLAN_MAX_SIZE))
  addPlan(@Req() req: any, @Param('id', ParseIntPipe) id: number, @UploadedFile() file: Express.Multer.File, @Body('title') title?: string) {
    return this.tour.addPlan(id, req.user.userId, file, title);
  }

  @Roles('USER', 'ADMIN')
  @Patch('plans/:planId')
  updatePlan(@Req() req: any, @Param('id', ParseIntPipe) id: number, @Param('planId', ParseIntPipe) planId: number, @Body() body: any) {
    return this.tour.updatePlan(id, req.user.userId, planId, body ?? {});
  }

  @Roles('USER', 'ADMIN')
  @Delete('plans/:planId')
  deletePlan(@Req() req: any, @Param('id', ParseIntPipe) id: number, @Param('planId', ParseIntPipe) planId: number) {
    return this.tour.deletePlan(id, req.user.userId, planId);
  }

  @Roles('USER', 'ADMIN')
  @Post('rooms')
  @UseInterceptors(upload('panorama', TOUR_PANORAMA_MAX_SIZE))
  createRoom(@Req() req: any, @Param('id', ParseIntPipe) id: number, @UploadedFile() file: Express.Multer.File | undefined, @Body() body: any) {
    return this.tour.createRoom(id, req.user.userId, body ?? {}, file);
  }

  @Roles('USER', 'ADMIN')
  @Patch('rooms/:roomId')
  updateRoom(@Req() req: any, @Param('id', ParseIntPipe) id: number, @Param('roomId', ParseIntPipe) roomId: number, @Body() body: any) {
    return this.tour.updateRoom(id, req.user.userId, roomId, body ?? {});
  }

  @Roles('USER', 'ADMIN')
  @Post('rooms/:roomId/panorama')
  @UseInterceptors(upload('panorama', TOUR_PANORAMA_MAX_SIZE))
  setPanorama(@Req() req: any, @Param('id', ParseIntPipe) id: number, @Param('roomId', ParseIntPipe) roomId: number, @UploadedFile() file: Express.Multer.File) {
    return this.tour.setRoomPanorama(id, req.user.userId, roomId, file);
  }

  /** Снимки — партиями через POST /listings/:id/360/interior/frames, затем этот commit. */
  @Roles('USER', 'ADMIN')
  @Post('rooms/:roomId/commit')
  commitRoom(
    @Req() req: any,
    @Param('id', ParseIntPipe) id: number,
    @Param('roomId', ParseIntPipe) roomId: number,
    @Body() body: { uploadId?: string; shots?: unknown; hfov?: unknown },
  ) {
    return this.tour.commitRoom(id, req.user.userId, roomId, assertUploadId(body?.uploadId), body?.shots, body?.hfov);
  }

  @Roles('USER', 'ADMIN')
  @Delete('rooms/:roomId')
  deleteRoom(@Req() req: any, @Param('id', ParseIntPipe) id: number, @Param('roomId', ParseIntPipe) roomId: number) {
    return this.tour.deleteRoom(id, req.user.userId, roomId);
  }
}
