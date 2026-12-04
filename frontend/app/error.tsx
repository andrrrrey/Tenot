'use client';
import { useT } from "@/i18n/I18nProvider";

export default function GlobalError({
  reset,
}: {
  error: Error & { digest?: string };
  reset: () => void;
}) {
  const { t } = useT();
  return (
    <div style={{ textAlign: 'center', padding: '60px 16px' }}>
      <h2 style={{ marginBottom: 8 }}>{t('error.title')}</h2>
      <p style={{ color: 'var(--muted)', marginBottom: 24 }}>
        {t('error.hint')}
      </p>
      <button
        className="btn primary"
        onClick={() => {
          reset();
          window.location.reload();
        }}
      >
        {t('error.reload')}
      </button>
    </div>
  );
}
