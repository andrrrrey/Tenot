import { api } from '@/lib/api';
import type { PublicLegal } from './users';

export type ListingImage = {
  id: number;
  url: string;
  type: string;
  isCover: boolean;
  order: number;
};

export type Listing = {
  id: number;
  title: string;
  article: string;
  description: string;
  price: number;
  isActive: boolean;
  status: 'PUBLISHED' | 'DRAFT';
  viewsCount?: number;
  _count?: { favorites: number };
  createdAt: string;
  category: { id: number; name: string; nameEn?: string | null; hasCarFilter?: boolean };
  images: ListingImage[];
  user: { id: number; email: string; name?: string; phone?: string; avatarUrl?: string | null; cityId?: number; city?: { id: number; name: string } | null } & PublicLegal;
  cityId: number | null;
  allCities?: boolean;
  city: { id: number; name: string } | null;
  carMakeId?: number | null;
  carModelId?: number | null;
  carYear?: number | null;
  carMake?: { id: number; name: string } | null;
  carModel?: { id: number; name: string; yearFrom: number; yearTo: number | null } | null;
  attributes?: ListingAttribute[];
  /** Есть 360°-вращение (бейдж в ленте). */
  has360?: boolean;
  /** Есть панорама салона 360°. */
  hasInterior?: boolean;
  /** Сводка 360° (только превью; кадры и панорама — через getListing360). */
  media360?: { kind: 'spin' | 'interior'; previewUrl: string; status?: string }[];
};

export type Spin360 = { frames: string[]; previewUrl: string; frameCount: number };
export type Interior360 = {
  url: string | null;
  previewUrl: string | null;
  status: 'processing' | 'ready' | 'failed';
  error: string | null;
};

export type ListingAttributeValue = string | number | boolean | string[] | null;
export type ListingAttribute = {
  id: number;
  categoryFieldId: number;
  textValue?: string | null;
  numberValue?: number | null;
  booleanValue?: boolean | null;
  jsonValue?: string[] | null;
  field: {
    id: number;
    label: string;
    labelEn?: string | null;
    type: string;
    unit?: string | null;
    options?: string[] | null;
    optionsEn?: string[] | null;
  };
};

export type AttributeFilter = { value?: string | number | boolean; min?: number; max?: number };

/** Порядок выдачи: relevance — с приоритетом объявлений с 360°-контентом (по умолчанию на сервере). */
export type ListingSort = 'relevance' | 'new' | 'cheap' | 'expensive';

export const getListings = (params?: {
  categoryId?: number;
  minPrice?: number;
  maxPrice?: number;
  search?: string;
  cityId?: number;
  carMakeId?: number;
  carModelId?: number;
  carYearFrom?: number;
  carYearTo?: number;
  attributeFilters?: Record<string, AttributeFilter>;
  /** Только объявления с 360°-вращением или панорамой салона. */
  has360?: boolean;
  sort?: ListingSort;
}) => {
  const qs = new URLSearchParams();
  if (params?.categoryId) qs.set('categoryId', String(params.categoryId));
  if (params?.minPrice !== undefined) qs.set('minPrice', String(params.minPrice));
  if (params?.maxPrice !== undefined) qs.set('maxPrice', String(params.maxPrice));
  if (params?.search) qs.set('search', params.search);
  if (params?.cityId) qs.set('cityId', String(params.cityId));
  if (params?.carMakeId) qs.set('carMakeId', String(params.carMakeId));
  if (params?.carModelId) qs.set('carModelId', String(params.carModelId));
  if (params?.carYearFrom) qs.set('carYearFrom', String(params.carYearFrom));
  if (params?.carYearTo) qs.set('carYearTo', String(params.carYearTo));
  if (params?.attributeFilters && Object.keys(params.attributeFilters).length) {
    qs.set('attributeFilters', JSON.stringify(params.attributeFilters));
  }
  if (params?.has360) qs.set('has360', 'true');
  if (params?.sort && params.sort !== 'relevance') qs.set('sort', params.sort);
  const q = qs.toString();
  return api.get<Listing[]>(`/listings${q ? `?${q}` : ''}`);
};

export const getListing = (id: number) => api.get<Listing>(`/listings/${id}`);

/** Кадры 360° — запрашиваются только после действия пользователя (ленивая загрузка). */
export const getListing360 = (id: number) =>
  api.get<{ spin: Spin360 | null; interior: Interior360 | null }>(`/listings/${id}/360`);

/** Registers a view (the backend ignores the owner's own views). Counted once per browser session. */
export const registerListingView = (id: number) => {
  const key = `viewed:listing:${id}`;
  try {
    if (sessionStorage.getItem(key)) return Promise.resolve(null);
    sessionStorage.setItem(key, '1');
  } catch {
    // storage unavailable — still count the view
  }
  return api.post<{ viewsCount: number }>(`/listings/${id}/view`).catch(() => null);
};

export const getFavoritesCount = (listing: Pick<Listing, '_count'>) => listing._count?.favorites ?? 0;

export const getMyListings = () => api.get<Listing[]>('/listings/my');

export const getUserListings = (userId: number) =>
  api.get<Listing[]>(`/listings/user/${userId}`);

export const getAveragePrice = (categoryId: number) =>
  api.get<{ avg: number | null }>(`/listings/average-price?categoryId=${categoryId}`);

export const getSearchSuggestions = (q: string) =>
  api.get<string[]>(`/listings/suggestions?q=${encodeURIComponent(q)}`);

export const getFuzzyCorrection = (q: string) =>
  api.get<{ correction: string | null; suggestions: string[] }>(
    `/listings/suggestions?q=${encodeURIComponent(q)}&fuzzy=true`,
  );

export const createListing = (payload: {
  title: string;
  description: string;
  price: number;
  categoryId: number;
  cityId?: number;
  allCities?: boolean;
  carMakeId?: number;
  carModelId?: number;
  carYear?: number;
  attributes?: Record<string, ListingAttributeValue>;
  status?: 'PUBLISHED' | 'DRAFT';
}) => api.post<Listing>('/listings', payload);

export const updateListing = (
  id: number,
  payload: {
    title?: string;
    description?: string;
    price?: number;
    categoryId?: number;
    cityId?: number | null;
    allCities?: boolean;
    carMakeId?: number | null;
    carModelId?: number | null;
    carYear?: number | null;
    attributes?: Record<string, ListingAttributeValue>;
    status?: 'PUBLISHED' | 'DRAFT';
  },
) => api.patch<Listing>(`/listings/${id}`, payload);

export const toggleListing = (id: number, isActive: boolean) =>
  api.patch<Listing>(`/listings/${id}/toggle`, { isActive });

export const deleteListing = (id: number) =>
  api.del<{ deleted: boolean }>(`/listings/${id}`);

// ── Media API ─────────────────────────────────────────────────────────────────

export const uploadListingMedia = (
  listingId: number,
  files: File[],
  coverIndex?: number,
) => {
  const formData = new FormData();
  files.forEach((f) => formData.append('files', f));
  if (coverIndex !== undefined) formData.append('coverIndex', String(coverIndex));
  return api.upload<Listing>(`/listings/${listingId}/media`, formData, 'POST');
};

export const deleteListingMedia = (listingId: number, mediaId: number) =>
  api.del<{ deleted: boolean }>(`/listings/${listingId}/media/${mediaId}`);

export const setListingCover = (listingId: number, mediaId: number) =>
  api.patch<ListingImage>(`/listings/${listingId}/media/${mediaId}/cover`, {});

/** Helper: get the cover image URL (falls back to first image) */
export const getCoverUrl = (images: ListingImage[]): string | null => {
  if (!images?.length) return null;
  const cover = images.find((i) => i.type === 'image' && i.isCover);
  if (cover) return cover.url;
  const firstImage = images.find((i) => i.type === 'image');
  return firstImage?.url ?? null;
};

// ── Машинный перевод (п. 2.9) ────────────────────────────────────────────────
export type ListingTranslation = {
  lang: 'en' | 'ru';
  sourceLang: string | null;
  title: string;
  description: string;
  cached: boolean;
};

export const getListingTranslation = (id: number, lang: 'en' | 'ru') =>
  api.get<ListingTranslation>(`/listings/${id}/translation?lang=${lang}`);

let translationStatus: Promise<boolean> | null = null;
/** Настроен ли перевод на сервере (кэшируется на время жизни страницы). */
export function isTranslationEnabled(): Promise<boolean> {
  translationStatus ??= api
    .get<{ enabled: boolean }>('/translation/status')
    .then((r) => r.enabled)
    .catch(() => {
      translationStatus = null;
      return false;
    });
  return translationStatus;
}
