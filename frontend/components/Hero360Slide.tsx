import Link from 'next/link';
import { Car360Illustration } from '@/components/Car360Illustration';
import type { Locale } from '@/i18n/config';
import { translate } from '@/i18n/translate';

const BENEFITS = [
  { title: 'hero360.b1.title', text: 'hero360.b1.text' },
  { title: 'hero360.b2.title', text: 'hero360.b2.text' },
  { title: 'hero360.b3.title', text: 'hero360.b3.text' },
] as const;

/** Второй слайд героя: реклама объявлений с панорамой 360°. */
export function Hero360Slide({ locale }: { locale: Locale }) {
  const t = (key: Parameters<typeof translate>[1]) => translate(locale, key);
  return (
    <div className="grid hero-360" style={{ alignItems: 'center', position: 'relative' }}>
      <div className="hero-main" style={{ gridColumn: 'span 6' }}>
        <div className="badge" style={{ marginBottom: 16 }}>{t('hero360.badge')}</div>
        <h2 className="h1">
          {t('hero360.titleA')} <span style={{ color: 'var(--brand)' }}>360°</span>
          <br />
          {t('hero360.titleB')}
        </h2>
        <ul className="hero-360-list">
          {BENEFITS.map((b) => (
            <li key={b.title}>
              <span className="hero-360-check" aria-hidden>✓</span>
              <span>
                <b>{t(b.title)}.</b> <span className="hero-360-desc">{t(b.text)}</span>
              </span>
            </li>
          ))}
        </ul>
        <Link href="/add" className="btn primary" style={{ marginTop: 18, display: 'inline-flex' }}>
          {t('hero360.cta')}
        </Link>
      </div>
      <div className="hero-how hero-360-art" style={{ gridColumn: 'span 6' }}>
        <Car360Illustration className="hero-360-svg" />
      </div>
    </div>
  );
}
