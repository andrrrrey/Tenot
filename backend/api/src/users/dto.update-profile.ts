import { BadRequestException } from '@nestjs/common';
import { Transform } from 'class-transformer';
import { IsIn, IsInt, IsOptional, IsString, MaxLength } from 'class-validator';
import { normalizeRuPhone } from '../auth/otp/phone.util';

export const SUPPORTED_LOCALES = ['ru', 'en'] as const;
export type AppLocale = (typeof SUPPORTED_LOCALES)[number];

export class UpdateProfileDto {
  @IsOptional()
  @IsString()
  @MaxLength(120)
  name?: string;

  /** Пустая строка — удалить номер; иначе только +7 и 10 цифр, хранится как +7XXXXXXXXXX. */
  @IsOptional()
  @Transform(({ value }) => {
    if (value === null || value === undefined) return value;
    const raw = String(value).trim();
    if (!raw) return '';
    const phone = normalizeRuPhone(raw);
    if (!phone) throw new BadRequestException('Телефон должен быть российским: +7 и 10 цифр');
    return phone;
  })
  @IsString()
  phone?: string;

  @IsOptional()
  @Transform(({ value }) => (value === null || value === '' ? null : Number(value)))
  @IsInt()
  cityId?: number | null;

  @IsOptional()
  @IsIn(SUPPORTED_LOCALES)
  locale?: AppLocale;
}
