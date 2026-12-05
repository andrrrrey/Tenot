import { IsIn, IsOptional, IsString, MaxLength } from 'class-validator';
import type { LegalKind } from './legal-validators';

/** Тело PUT /users/me/legal. Формат и контрольные суммы проверяет LegalService (validateLegal). */
export class LegalProfileDto {
  @IsIn(['COMPANY', 'ENTREPRENEUR'])
  kind!: LegalKind;

  @IsString() @MaxLength(300) name!: string;
  @IsString() @MaxLength(20) inn!: string;
  @IsOptional() @IsString() @MaxLength(20) kpp?: string | null;
  @IsString() @MaxLength(20) ogrn!: string;
  @IsString() @MaxLength(500) legalAddress!: string;
  @IsString() @MaxLength(200) bankName!: string;
  @IsString() @MaxLength(20) bik!: string;
  @IsString() @MaxLength(30) bankAccount!: string;
  @IsString() @MaxLength(30) corrAccount!: string;
  @IsOptional() @IsString() @MaxLength(200) email?: string | null;
}
