import { api } from '@/lib/api';
import type { AccountType, LegalInput, LegalProfile } from '@/lib/legal';

/** Тип аккаунта и наименование компании/ИП — публичная часть (реквизиты не раскрываются). */
export type PublicLegal = {
  accountType?: AccountType;
  legalProfile?: { name: string } | null;
  /** «Проверенный продавец» (п. 2.14) */
  isVerifiedSeller?: boolean;
};

export type UserProfile = {
  id: number;
  email: string;
  name: string | null;
  phone: string | null;
  avatarUrl: string | null;
  role: string;
  createdAt: string;
  cityId: number | null;
  city: { id: number; name: string } | null;
} & PublicLegal;

export type PublicUserProfile = {
  id: number;
  name: string | null;
  phone: string | null;
  avatarUrl: string | null;
  createdAt: string;
  cityId: number | null;
  city: { id: number; name: string } | null;
} & PublicLegal;

export const getMyProfile = () => api.get<UserProfile>('/users/me');

export const updateMyProfile = (data: { name?: string; phone?: string; cityId?: number | null }) =>
  api.patch<UserProfile>('/users/me', data);

export const uploadAvatar = (file: File) => {
  const formData = new FormData();
  formData.append('avatar', file);
  return api.upload<UserProfile>('/users/me/avatar', formData, 'POST');
};

export const getPublicProfile = (userId: number) =>
  api.get<PublicUserProfile>(`/users/${userId}/public`);

export type LegalState = { accountType: AccountType; profile: LegalProfile | null };

export const getLegalProfile = () => api.get<LegalState>('/users/me/legal');
export const saveLegalProfile = (data: LegalInput) => api.put<LegalState>('/users/me/legal', data);
export const deleteLegalProfile = () => api.del<LegalState>('/users/me/legal');
