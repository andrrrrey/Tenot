'use client';

import { useEffect, useState } from 'react';
import { useT } from '@/i18n/I18nProvider';
import { getListingTranslation, isTranslationEnabled, type ListingTranslation } from '@/services/listings';

/**
 * Язык перевода: в EN-интерфейсе — английский; в RU — английский для русского текста
 * и русский для текста без кириллицы (объявление уже на английском).
 */
export function translationTarget(text: string, locale: string): 'en' | 'ru' {
  if (locale === 'en') return 'en';
  return /[а-яё]/i.test(text) ? 'en' : 'ru';
}

/** Состояние перевода объявления: кнопка «Перевести / Показать оригинал». */
export function useListingTranslation(listing: { id: number; title: string; description: string } | null) {
  const { locale } = useT();
  const [enabled, setEnabled] = useState(false);
  const [shown, setShown] = useState(false);
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [data, setData] = useState<ListingTranslation | null>(null);
  const target = listing ? translationTarget(`${listing.title} ${listing.description}`, locale) : 'en';

  useEffect(() => {
    isTranslationEnabled().then(setEnabled);
  }, []);

  // Объявление или язык сменились — прежний перевод неактуален
  useEffect(() => {
    setShown(false);
    setData(null);
    setError(null);
  }, [listing?.id, listing?.title, listing?.description, target]);

  const toggle = async () => {
    if (!listing) return;
    if (shown) {
      setShown(false);
      return;
    }
    setError(null);
    if (!data) {
      setLoading(true);
      try {
        setData(await getListingTranslation(listing.id, target));
      } catch (e: any) {
        setError(e?.message || 'error');
        setLoading(false);
        return;
      }
      setLoading(false);
    }
    setShown(true);
  };

  return {
    enabled,
    target,
    shown,
    loading,
    error,
    toggle,
    title: shown && data ? data.title : listing?.title ?? '',
    description: shown && data ? data.description : listing?.description ?? '',
  };
}

export function TranslateButton({ tr }: { tr: ReturnType<typeof useListingTranslation> }) {
  const { t } = useT();
  if (!tr.enabled) return null;
  const label = tr.loading
    ? t('translate.loading')
    : tr.shown
      ? t('translate.showOriginal')
      : tr.target === 'en'
        ? t('translate.toEnglish')
        : t('translate.toRussian');
  return (
    <div style={{ display: 'flex', alignItems: 'center', gap: 10, flexWrap: 'wrap' }}>
      <button
        type="button"
        className="btn"
        onClick={tr.toggle}
        disabled={tr.loading}
        style={{ padding: '6px 12px', fontSize: 13, gap: 6 }}
        aria-pressed={tr.shown}
      >
        <svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round">
          <path d="M4 5h8M8 3v2m2.5 0C9.6 9 7.4 12.2 4 14m3-6c1.2 2.4 3.3 4.4 6 5.5" />
          <path d="m13 21 4-9 4 9m-6.6-3h5.2" />
        </svg>
        {label}
      </button>
      {tr.shown && <span className="muted" style={{ fontSize: 12 }}>{t('translate.machineNote')}</span>}
      {tr.error && <span style={{ fontSize: 12, color: '#b91c1c' }}>{t('translate.error')}</span>}
    </div>
  );
}
