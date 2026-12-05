import { BadRequestException, Injectable } from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { LegalProfileDto } from './dto.legal-profile';
import { LEGAL_ERRORS, normalizeLegal, validateLegal } from './legal-validators';

/** Публичная часть: тип аккаунта и наименование — для профиля продавца и объявлений. */
export const PUBLIC_LEGAL_SELECT = { accountType: true, legalProfile: { select: { name: true } } } as const;

const LEGAL_SELECT = {
  name: true, inn: true, kpp: true, ogrn: true, legalAddress: true, bankName: true,
  bik: true, bankAccount: true, corrAccount: true, email: true, updatedAt: true,
} as const;

/** Блок плательщика для будущего модуля счетов. */
export type InvoicePayer = {
  kind: 'COMPANY' | 'ENTREPRENEUR';
  name: string;
  inn: string;
  kpp: string | null;
  ogrn: string;
  address: string;
  bank: { name: string; bik: string; account: string; corrAccount: string };
  email: string | null;
};

@Injectable()
export class LegalService {
  constructor(private prisma: PrismaService) {}

  async get(userId: number) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { accountType: true, legalProfile: { select: LEGAL_SELECT } },
    });
    return { accountType: user?.accountType ?? 'PERSON', profile: user?.legalProfile ?? null };
  }

  async save(userId: number, dto: LegalProfileDto) {
    const v = normalizeLegal(dto);
    const bad = validateLegal(v);
    if (bad.length) {
      throw new BadRequestException({
        statusCode: 400,
        message: bad.map((f) => LEGAL_ERRORS[f]),
        fields: bad,
        error: 'Bad Request',
      });
    }
    const { kind, ...data } = v;
    await this.prisma.$transaction([
      this.prisma.legalProfile.upsert({ where: { userId }, create: { userId, ...data }, update: data }),
      this.prisma.user.update({ where: { id: userId }, data: { accountType: kind } }),
    ]);
    return this.get(userId);
  }

  /** Возврат к частному лицу: реквизиты удаляются. */
  async remove(userId: number) {
    await this.prisma.$transaction([
      this.prisma.legalProfile.deleteMany({ where: { userId } }),
      this.prisma.user.update({ where: { id: userId }, data: { accountType: 'PERSON' } }),
    ]);
    return this.get(userId);
  }

  /** Данные для счёта; null — частное лицо или реквизиты не заполнены. */
  async getInvoicePayer(userId: number): Promise<InvoicePayer | null> {
    const { accountType, profile: p } = await this.get(userId);
    if (accountType === 'PERSON' || !p) return null;
    return {
      kind: accountType,
      name: p.name,
      inn: p.inn,
      kpp: p.kpp,
      ogrn: p.ogrn,
      address: p.legalAddress,
      bank: { name: p.bankName, bik: p.bik, account: p.bankAccount, corrAccount: p.corrAccount },
      email: p.email,
    };
  }
}
