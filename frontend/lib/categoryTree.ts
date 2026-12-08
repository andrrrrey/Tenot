import type { Category } from '@/services/categories';

export type FlatCategory = Category & { depth: number };

export function flattenCategories(categories: Category[], depth = 0): FlatCategory[] {
  return categories.flatMap((category) => [
    { ...category, depth },
    ...flattenCategories(category.children || [], depth + 1),
  ]);
}

export function findCategory(categories: Category[], id: number): Category | null {
  for (const category of categories) {
    if (category.id === id) return category;
    const child = findCategory(category.children || [], id);
    if (child) return child;
  }
  return null;
}

/** Недвижимость: план и 360°-панорамы комнат. */
export function categoryHasRealEstateProfile(categories: Category[], id: number) {
  const category = findCategory(categories, id);
  const key = category?.templateKey ?? '';
  return category?.filterProfile === 'REAL_ESTATE' || key === 'root:REAL_ESTATE' || key.startsWith('real_estate:');
}

/** Раздел «Транспорт» — для него доступна панорама салона (как на сервере). */
export function categoryIsTransport(categories: Category[], id: number) {
  const key = findCategory(categories, id)?.templateKey ?? '';
  return key === 'root:TRANSPORT' || key.startsWith('transport:');
}

export function categoryHasAutoProfile(categories: Category[], id: number) {
  const category = findCategory(categories, id);
  return category?.filterProfile === 'AUTO' || !!category?.hasCarFilter;
}
