import { api } from '@/lib/api';
import type { Listing } from './listings';

export type AdminUser = {
  id: number; email: string | null; phone?: string | null; authPhone?: string | null; name?: string; role: 'USER' | 'ADMIN'; createdAt: string;
  accountType?: 'PERSON' | 'COMPANY' | 'ENTREPRENEUR';
  legalProfile?: { name: string; inn: string } | null;
  // Черный список (п. 2.14): данные, сохранённые при блокировке
  isBlocked?: boolean;
  blockReason?: string | null;
  blockedAt?: string | null;
  blockedPhone?: string | null;
  blockedIpMask?: string | null;
  // Белый список и «Проверенный продавец»
  isPartner?: boolean;
  isVerifiedSeller?: boolean;
};

/** Фильтр списка: blocked — черный список, partners — белый список, verified — проверенные продавцы. */
export type AdminUserStatus = '' | 'blocked' | 'partners' | 'verified';
export type Stats = { users: number; listings: number; chats: number; messages: number; reviews: number; pendingReviews: number };

export type AdminReview = {
  id: number;
  authorId: number;
  targetId: number;
  rating: number;
  satisfaction: string;
  liked: string;
  disliked: string;
  listingId: number | null;
  status: 'PENDING' | 'APPROVED' | 'REJECTED';
  createdAt: string;
  author: { id: number; email: string; name: string | null; avatarUrl: string | null };
  target: { id: number; email: string; name: string | null };
  listing?: { id: number; title: string } | null;
};

export const adminGetUsers = (status: AdminUserStatus = '') =>
  api.get<AdminUser[]>(`/admin/users${status ? `?status=${status}` : ''}`);
export const adminBlockUser = (id: number, reason: string) => api.patch<AdminUser>(`/admin/users/${id}/block`, { reason });
export const adminUnblockUser = (id: number) => api.patch<AdminUser>(`/admin/users/${id}/unblock`);
export const adminSetUserFlags = (id: number, flags: { isPartner?: boolean; isVerifiedSeller?: boolean }) =>
  api.patch<AdminUser>(`/admin/users/${id}/flags`, flags);
/** Полные реквизиты компании / ИП пользователя. */
export const adminGetUserLegal = (id: number) => api.get<Record<string, string | null> | null>(`/admin/users/${id}/legal`);
export const adminSetUserRole = (id: number, role: AdminUser['role']) =>
  api.patch<AdminUser>(`/admin/users/${id}/role`, { role });

export const adminGetListings = (filters?: {
  search?: string;
  categoryId?: number;
  userId?: number;
  isActive?: boolean;
}) => {
  const qs = new URLSearchParams();
  if (filters?.search) qs.set('search', filters.search);
  if (filters?.categoryId) qs.set('categoryId', String(filters.categoryId));
  if (filters?.userId) qs.set('userId', String(filters.userId));
  if (filters?.isActive !== undefined) qs.set('isActive', String(filters.isActive));
  const q = qs.toString();
  return api.get<Listing[]>(`/admin/listings${q ? `?${q}` : ''}`);
};

export const adminToggleListing = (id: number, isActive: boolean) =>
  api.patch<Listing>(`/admin/listings/${id}/toggle`, { isActive });

export const adminChangeListingOwner = (id: number, userId: number) =>
  api.patch<Listing>(`/admin/listings/${id}/owner`, { userId });

export const adminBulkChangeOwner = (listingIds: number[], userId: number) =>
  api.patch<{ count: number }>(`/admin/listings/bulk-owner`, { listingIds, userId });

export const adminGetStats = () => api.get<Stats>('/admin/stats');

export const adminGetReviews = (status?: string) =>
  api.get<AdminReview[]>(`/admin/reviews${status ? `?status=${status}` : ''}`);

export const adminApproveReview = (id: number) =>
  api.patch<AdminReview>(`/admin/reviews/${id}/approve`);

export const adminRejectReview = (id: number) =>
  api.patch<AdminReview>(`/admin/reviews/${id}/reject`);

// ── Настройки и ключи внешних сервисов ──────────────────────────────────────
export type AdminSetting = {
  key: string;
  group: string;
  label: string;
  hint: string | null;
  secret: boolean;
  type: 'text' | 'select';
  options: { value: string; label: string }[] | null;
  env: string | null;
  /** Откуда взято текущее значение: админка, переменная окружения, значение по умолчанию. */
  source: 'admin' | 'env' | 'default' | 'none';
  isSet: boolean;
  /** Для секретов — только маска. */
  value: string | null;
};
export type AdminSettings = { groups: Record<string, string>; settings: AdminSetting[] };

export const adminGetSettings = () => api.get<AdminSettings>('/admin/settings');
export const adminUpdateSettings = (values: Record<string, string | null>) =>
  api.put<AdminSettings>('/admin/settings', { values });
export const adminTestTranslation = () =>
  api.post<{ ok: boolean; text?: string; error?: string }>('/admin/settings/test-translation');

export type CategoryTranslationJob = {
  running: boolean; startedAt: string | null; finishedAt: string | null;
  strings: number; categories: number; fields: number; error: string | null;
};
export const adminCategoryTranslationStatus = () => api.get<CategoryTranslationJob>('/admin/translation/categories');
export const adminStartCategoryTranslation = () => api.post<CategoryTranslationJob>('/admin/translation/categories');
