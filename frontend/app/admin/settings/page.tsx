'use client';

import { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useRequireRole } from '@/hooks/useRequireRole';
import {
  adminCategoryTranslationStatus,
  adminGetSettings,
  adminStartCategoryTranslation,
  adminTestTranslation,
  adminUpdateSettings,
  type AdminSetting,
  type AdminSettings,
  type CategoryTranslationJob,
} from '@/services/admin';

const SOURCE_LABEL: Record<AdminSetting['source'], string> = {
  admin: 'задано в админке',
  env: 'из переменной окружения сервера',
  default: 'значение по умолчанию',
  none: 'не задано',
};

/**
 * Ключи и настройки внешних сервисов (Yandex Cloud и др.). Хранятся в БД, секреты — зашифрованными;
 * изменения действуют сразу, без перезапуска сервера. Новые ключи добавляются в
 * backend/api/src/settings/settings.registry.ts и появляются здесь автоматически.
 */
export default function AdminSettingsPage() {
  const { loading } = useRequireRole(['ADMIN']);
  const [data, setData] = useState<AdminSettings | null>(null);
  const [draft, setDraft] = useState<Record<string, string>>({});
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState<{ ok: boolean; text: string } | null>(null);
  const [test, setTest] = useState<{ ok: boolean; text: string } | null>(null);
  const [job, setJob] = useState<CategoryTranslationJob | null>(null);
  const poll = useRef<ReturnType<typeof setInterval> | null>(null);

  const load = () => adminGetSettings().then(setData).catch((e) => setMsg({ ok: false, text: e.message }));

  useEffect(() => {
    if (loading) return;
    load();
    adminCategoryTranslationStatus().then(setJob).catch(() => {});
    return () => {
      if (poll.current) clearInterval(poll.current);
    };
  }, [loading]);

  if (loading) return null;

  const change = (key: string, value: string) => {
    setDraft((d) => ({ ...d, [key]: value }));
    setMsg(null);
  };

  const save = async (values: Record<string, string | null>) => {
    setBusy(true);
    setMsg(null);
    try {
      setData(await adminUpdateSettings(values));
      setDraft((d) => {
        const next = { ...d };
        Object.keys(values).forEach((k) => delete next[k]);
        return next;
      });
      setMsg({ ok: true, text: 'Сохранено. Новые значения уже действуют.' });
    } catch (e: any) {
      setMsg({ ok: false, text: e.message || 'Ошибка сохранения' });
    } finally {
      setBusy(false);
    }
  };

  const runTest = async () => {
    setTest({ ok: true, text: 'Проверяем…' });
    try {
      const r = await adminTestTranslation();
      setTest(r.ok ? { ok: true, text: `Работает: «${r.text}»` } : { ok: false, text: r.error || 'Ошибка' });
    } catch (e: any) {
      setTest({ ok: false, text: e.message });
    }
  };

  const startJob = async () => {
    if (!confirm('Перевести на английский все категории и характеристики, у которых нет EN-названия? Заполненные вручную не изменятся.')) return;
    try {
      setJob(await adminStartCategoryTranslation());
    } catch (e: any) {
      setMsg({ ok: false, text: e.message });
      return;
    }
    if (poll.current) clearInterval(poll.current);
    poll.current = setInterval(async () => {
      const s = await adminCategoryTranslationStatus().catch(() => null);
      if (s) setJob(s);
      if (s && !s.running && poll.current) clearInterval(poll.current);
    }, 2000);
  };

  const groups = data ? Object.entries(data.groups) : [];

  return (
    <div style={{ maxWidth: 760 }}>
      <div style={{ marginBottom: 12 }}><Link href="/admin">← Админка</Link></div>
      <h1 className="h2">Настройки и ключи</h1>
      <p className="muted" style={{ fontSize: 13, marginTop: 4 }}>
        Ключи внешних сервисов хранятся в базе данных (секретные — в зашифрованном виде) и применяются сразу,
        без перезапуска сервера. Если значение здесь не задано, используется переменная окружения сервера.
      </p>

      {msg && <div className={`alert ${msg.ok ? 'success' : 'error'}`} style={{ margin: '12px 0' }}>{msg.text}</div>}

      {!data && <div className="muted">Загрузка…</div>}

      {groups.map(([group, title]) => {
        const items = data!.settings.filter((s) => s.group === group);
        const groupDraft = Object.fromEntries(items.filter((s) => s.key in draft).map((s) => [s.key, draft[s.key]]));
        return (
          <div key={group} className="card" style={{ padding: 20, marginTop: 16 }}>
            <div className="h2" style={{ fontSize: 17, marginBottom: 14 }}>{title}</div>
            <div style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
              {items.map((s) => (
                <SettingField key={s.key} s={s} value={draft[s.key]} onChange={(v) => change(s.key, v)}
                  onClear={() => save({ [s.key]: null })} busy={busy} />
              ))}
            </div>
            <div style={{ display: 'flex', gap: 8, marginTop: 18, flexWrap: 'wrap' }}>
              <button className="btn primary" disabled={busy || !Object.keys(groupDraft).length} onClick={() => save(groupDraft)}>
                Сохранить
              </button>
              {group === 'translate' && (
                <button className="btn" onClick={runTest} disabled={busy}>Проверить перевод</button>
              )}
            </div>
            {group === 'translate' && test && (
              <div className={`alert ${test.ok ? 'success' : 'error'}`} style={{ marginTop: 12 }}>{test.text}</div>
            )}
            {group === 'translate' && (
              <div style={{ marginTop: 20, paddingTop: 16, borderTop: '1px solid var(--line, #e5e7eb)' }}>
                <div style={{ fontWeight: 600, marginBottom: 6 }}>EN-названия категорий и характеристик</div>
                <div className="muted" style={{ fontSize: 13, marginBottom: 10 }}>
                  Заполняет пустые английские названия категорий, подписей и вариантов полей через переводчик.
                  Значения, введённые вручную в разделе «Категории», не меняются.
                </div>
                <button className="btn" onClick={startJob} disabled={!!job?.running}>
                  {job?.running ? 'Переводим…' : 'Перевести категории'}
                </button>
                {job?.startedAt && (
                  <div className="muted" style={{ fontSize: 13, marginTop: 8 }}>
                    {job.running ? 'Выполняется' : job.error ? `Ошибка: ${job.error}` : 'Готово'}
                    {' — '}строк: {job.strings}, категорий: {job.categories}, полей: {job.fields}
                  </div>
                )}
              </div>
            )}
          </div>
        );
      })}
    </div>
  );
}

function SettingField({ s, value, onChange, onClear, busy }: {
  s: AdminSetting; value: string | undefined; onChange: (v: string) => void; onClear: () => void; busy: boolean;
}) {
  return (
    <label style={{ display: 'block' }}>
      <div className="field-label" style={{ display: 'flex', justifyContent: 'space-between', gap: 8 }}>
        <span>{s.label}</span>
        <span className="muted" style={{ fontWeight: 400, fontSize: 12 }}>{SOURCE_LABEL[s.source]}</span>
      </div>
      {s.type === 'select' && s.options ? (
        <select className="input" value={value ?? s.value ?? ''} onChange={(e) => onChange(e.target.value)}>
          {s.options.map((o) => <option key={o.value} value={o.value}>{o.label}</option>)}
        </select>
      ) : (
        <input
          className="input"
          name={s.key}
          type={s.secret ? 'password' : 'text'}
          autoComplete="off"
          value={value ?? (s.secret ? '' : s.value ?? '')}
          placeholder={s.secret ? (s.isSet ? `Сохранён: ${s.value} — введите новый, чтобы заменить` : 'Не задан') : ''}
          onChange={(e) => onChange(e.target.value)}
        />
      )}
      {s.hint && <div className="muted" style={{ fontSize: 12, marginTop: 4 }}>{s.hint}</div>}
      {s.source === 'admin' && (
        <button type="button" className="btn" disabled={busy} onClick={onClear}
          style={{ marginTop: 6, padding: '3px 10px', fontSize: 12 }}>
          {s.env ? `Удалить из админки (будет использоваться ${s.env}, если задана)` : 'Удалить значение'}
        </button>
      )}
    </label>
  );
}
