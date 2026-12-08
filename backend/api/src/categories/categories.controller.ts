import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { diskStorage } from 'multer';
import { extname } from 'path';
import { mkdirSync } from 'fs';
import { CategoriesService, CategoryFieldInput } from './categories.service';
import { Roles } from '../auth/roles.decorator';
import { Public } from '../auth/public.decorator';
import { SettingsService } from '../settings/settings.service';

/** Виртуальная категория «Объявления 360°»: все объявления с вращением, салоном или туром. */
export type Category360 = { key: '360'; showOnHome: boolean; imageUrl: string | null; count: number };

const UPLOAD_DIR = './uploads/categories';
mkdirSync(UPLOAD_DIR, { recursive: true });

const imageStorage = diskStorage({
  destination: UPLOAD_DIR,
  filename: (_req, file, cb) => {
    const uniqueSuffix = `${Date.now()}-${Math.random().toString(36).slice(2)}`;
    cb(null, `${uniqueSuffix}${extname(file.originalname)}`);
  },
});

const imageFileFilter = (_req: any, file: Express.Multer.File, cb: any) => {
  if (!file.mimetype.match(/^image\/(jpeg|jpg|png|gif|webp|svg\+xml)$/)) {
    return cb(new Error('Only image files are allowed'), false);
  }
  cb(null, true);
};

@Controller('categories')
export class CategoriesController {
  constructor(private service: CategoriesService, private settings: SettingsService) {}

  @Public()
  @Get()
  findAll() {
    return this.service.findAll();
  }

  @Public()
  @Get('special/360')
  async category360(): Promise<Category360> {
    return {
      key: '360',
      showOnHome: (await this.settings.get('category360.showOnHome')) !== 'off',
      imageUrl: (await this.settings.get('category360.imageUrl')) || null,
      count: await this.service.count360(),
    };
  }

  @Roles('ADMIN')
  @Patch('special/360')
  @UseInterceptors(
    FileInterceptor('image', {
      storage: imageStorage,
      fileFilter: imageFileFilter,
      limits: { fileSize: 5 * 1024 * 1024 },
    }),
  )
  async updateCategory360(
    @UploadedFile() file: Express.Multer.File,
    @Body() body: { showOnHome?: string; removeImage?: string },
  ) {
    const values: Record<string, string | null> = {};
    if (body.showOnHome !== undefined) values['category360.showOnHome'] = body.showOnHome === 'false' ? 'off' : 'on';
    if (file) values['category360.imageUrl'] = `/uploads/categories/${file.filename}`;
    else if (body.removeImage === 'true') values['category360.imageUrl'] = null;
    await this.settings.update(values);
    return this.category360();
  }

  @Public()
  @Get(':id/fields')
  fields(@Param('id') id: string) {
    return this.service.getEffectiveFields(+id);
  }

  @Roles('ADMIN')
  @Post('sync-templates')
  syncTemplates() {
    return this.service.syncTemplates(true);
  }

  @Roles('ADMIN')
  @Post()
  @UseInterceptors(
    FileInterceptor('image', {
      storage: imageStorage,
      fileFilter: imageFileFilter,
      limits: { fileSize: 5 * 1024 * 1024 },
    }),
  )
  create(
    @UploadedFile() file: Express.Multer.File,
    @Body() body: { name: string; parentId?: string },
  ) {
    const imageUrl = file ? `/uploads/categories/${file.filename}` : undefined;
    return this.service.create({
      name: body.name,
      imageUrl,
      parentId: body.parentId ? Number(body.parentId) : undefined,
    });
  }

  @Roles('ADMIN')
  @Patch(':id')
  @UseInterceptors(
    FileInterceptor('image', {
      storage: imageStorage,
      fileFilter: imageFileFilter,
      limits: { fileSize: 5 * 1024 * 1024 },
    }),
  )
  update(
    @Param('id') id: string,
    @UploadedFile() file: Express.Multer.File,
    @Body() body: { name?: string; nameEn?: string; hasCarFilter?: string; filterProfile?: string },
  ) {
    const data: { name?: string; nameEn?: string | null; imageUrl?: string; hasCarFilter?: boolean; filterProfile?: string } = {};
    if (body.name) data.name = body.name;
    if (body.nameEn !== undefined) data.nameEn = body.nameEn || null;
    if (file) data.imageUrl = `/uploads/categories/${file.filename}`;
    if (body.hasCarFilter !== undefined) data.hasCarFilter = body.hasCarFilter === 'true';
    if (body.filterProfile !== undefined) data.filterProfile = body.filterProfile;
    return this.service.update(+id, data);
  }

  @Roles('ADMIN')
  @Post(':id/fields')
  createField(@Param('id') id: string, @Body() body: CategoryFieldInput) {
    return this.service.createField(+id, body);
  }

  @Roles('ADMIN')
  @Patch(':id/fields/:fieldId')
  updateField(
    @Param('id') id: string,
    @Param('fieldId') fieldId: string,
    @Body() body: Partial<CategoryFieldInput>,
  ) {
    return this.service.updateField(+id, +fieldId, body);
  }

  @Roles('ADMIN')
  @Delete(':id/fields/:fieldId')
  removeField(@Param('id') id: string, @Param('fieldId') fieldId: string) {
    return this.service.removeField(+id, +fieldId);
  }

  @Roles('ADMIN')
  @Delete(':id')
  remove(@Param('id') id: string, @Query('force') force?: string) {
    return this.service.remove(+id, force === 'true');
  }
}
