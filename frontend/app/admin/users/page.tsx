'use client';

import { useEffect, useState } from 'react';
import { useRequireRole } from '@/hooks/useRequireRole';
import {
  adminBlockUser,
  adminGetUserLegal,
  adminGetUsers,
  adminSetUserFlags,
  adminSetUserRole,
  adminUnblockUser,
  type AdminUser,
  type AdminUserStatus,
} from '@/services/admin';

const FILTERS: { value: AdminUserStatus; label: string }[] = [
  { value: '', label: 'Все' },
  { value: 'blocked', label: 'Черный список' },
  { value: 'partners', label: 'Белый список (партнёры)' },
  { value: 'verified', label: 'Проверенные продавцы' },
];

const pill = (bg: string, color: string) => ({
  display: 'inline-block', padding: '2px 8px', borderRadius: 999, fontSize: 12, fontWeight: 700, background: bg, color,
});

export default function AdminUsers() {
  const { loading } = useRequireRole(['ADMIN']);
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [status, setStatus] = useState<AdminUserStatus>('');
  const [legal, setLegal] = useState<Record<number, Record<string, string | null> | null>>({});
  const [busy, setBusy] = useState<number | null>(null);

  useEffect(() => {
    adminGetUsers(status).then(setUsers).catch(() => setUsers([]));
  }, [status]);

  const replace = (updated: AdminUser) =>
    setUsers((prev) => prev.map((u) => (u.id === updated.id ? { ...u, ...updated } : u)));

  const run = async (id: number, action: () => Promise<AdminUser>) => {
    setBusy(id);
    try {
      replace(await action());
    } catch (e: any) {
      alert(e?.message || 'Не удалось выполнить действие');
    } finally {
      setBusy(null);
    }
  };

  const setRole = (id: number, role: AdminUser['role']) => run(id, () => adminSetUserRole(id, role));

  const block = (u: AdminUser) => {
    const reason = window.prompt(
      `Заблокировать ${u.email || u.phone || `#${u.id}`}?\n\nВсе объявления пользователя будут скрыты, войти и зарегистрироваться с его телефона будет нельзя.\n\nПричина блокировки:`,
    );
    if (reason === null) return;
    if (!reason.trim()) return alert('Укажите причину блокировки');
    return run(u.id, () => adminBlockUser(u.id, reason.trim()));
  };

  const unblock = (u: AdminUser) => {
    if (!confirm(`Разблокировать ${u.email || u.phone || `#${u.id}`}? Скрытые при блокировке объявления вернутся в выдачу.`)) return;
    return run(u.id, () => adminUnblockUser(u.id));
  };

  if (loading) return null;

  const typeLabel = (t?: string) => ({ COMPANY: 'Компания', ENTREPRENEUR: 'ИП' } as Record<string, string>)[t ?? ''] ?? 'Частное лицо';
  const LEGAL_LABELS: Record<string, string> = {
    name: 'Наименование', inn: 'ИНН', kpp: 'КПП', ogrn: 'ОГРН/ОГРНИП', legalAddress: 'Юр. адрес', bankName: 'Банк',
    bik: 'БИК', bankAccount: 'Р/с', corrAccount: 'К/с', email: 'Email для счетов',
  };
  const toggleLegal = async (id: number) => {
    if (id in legal) {
      setLegal(({ [id]: _, ...rest }) => rest);
      return;
    }
    const data = await adminGetUserLegal(id);
    setLegal((prev) => ({ ...prev, [id]: data }));
  };

  const roleLabel = (role: string) => {
    return { USER: 'Пользователь', ADMIN: 'Администратор' }[role] || role;
  };

  return (
    <div>
      <h1 className="h2">Пользователи</h1>
      <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', margin: '12px 0 16px' }}>
        {FILTERS.map((f) => (
          <button
            key={f.value}
            className={status === f.value ? 'btn primary' : 'btn'}
            onClick={() => setStatus(f.value)}
          >
            {f.label}
          </button>
        ))}
      </div>
      {users.length === 0 && <div className="muted">Нет пользователей</div>}
      {users.map((u) => (
        <div
          key={u.id}
          className="card"
          style={{ padding: 12, marginBottom: 10, ...(u.isBlocked ? { borderColor: '#fca5a5', background: '#fef2f2' } : {}) }}
        >
          <div style={{ display: 'flex', gap: 8, alignItems: 'center', flexWrap: 'wrap' }}>
            <b>{u.email || u.phone || `#${u.id}`}</b>
            <span className="muted">ID {u.id}</span>
            {u.isBlocked && <span style={pill('#fee2e2', '#b91c1c')}>Заблокирован</span>}
            {u.isPartner && <span style={pill('#dbeafe', '#1d4ed8')}>Партнёр</span>}
            {u.isVerifiedSeller && <span style={pill('#dcfce7', '#15803d')}>Проверенный продавец</span>}
          </div>
          <div className="muted">Роль: {roleLabel(u.role)}</div>
          <div className="muted">
            Тип: {typeLabel(u.accountType)}
            {u.legalProfile && <> — {u.legalProfile.name}, ИНН {u.legalProfile.inn}{' '}
              <button className="btn" style={{ padding: '2px 8px', fontSize: 12 }} onClick={() => toggleLegal(u.id)}>
                {u.id in legal ? 'Скрыть реквизиты' : 'Реквизиты'}
              </button>
            </>}
          </div>
          {legal[u.id] && (
            <div style={{ marginTop: 6, fontSize: 13 }}>
              {Object.entries(LEGAL_LABELS).map(([k, label]) => legal[u.id]?.[k] ? (
                <div key={k}><span className="muted">{label}:</span> {legal[u.id]?.[k]}</div>
              ) : null)}
            </div>
          )}
          {u.isBlocked && (
            <div style={{ marginTop: 6, fontSize: 13 }}>
              <div><span className="muted">Причина:</span> {u.blockReason}</div>
              {u.blockedAt && <div><span className="muted">Дата блокировки:</span> {new Date(u.blockedAt).toLocaleString('ru-RU')}</div>}
              <div><span className="muted">Телефон:</span> {u.blockedPhone ? `+${u.blockedPhone}` : '—'}</div>
              <div><span className="muted">Маска IP:</span> {u.blockedIpMask || '—'}</div>
            </div>
          )}
          <div style={{ marginTop: 8, display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
            <button className="btn" disabled={busy === u.id} onClick={() => setRole(u.id, 'USER')}>Пользователь</button>
            <button className="btn" disabled={busy === u.id} onClick={() => setRole(u.id, 'ADMIN')}>Администратор</button>
            {u.isBlocked ? (
              <button className="btn" disabled={busy === u.id} onClick={() => unblock(u)}>Разблокировать</button>
            ) : (
              <button
                className="btn"
                disabled={busy === u.id || u.role === 'ADMIN'}
                title={u.role === 'ADMIN' ? 'Сначала снимите роль администратора' : undefined}
                style={{ color: '#b91c1c' }}
                onClick={() => block(u)}
              >
                Заблокировать
              </button>
            )}
            <label style={{ display: 'inline-flex', gap: 6, alignItems: 'center', fontSize: 14 }}>
              <input
                type="checkbox"
                checked={!!u.isPartner}
                disabled={busy === u.id || !!u.isBlocked}
                onChange={(e) => run(u.id, () => adminSetUserFlags(u.id, { isPartner: e.target.checked }))}
              />
              Партнёр (белый список)
            </label>
            <label style={{ display: 'inline-flex', gap: 6, alignItems: 'center', fontSize: 14 }}>
              <input
                type="checkbox"
                checked={!!u.isVerifiedSeller}
                disabled={busy === u.id || !!u.isBlocked}
                onChange={(e) => run(u.id, () => adminSetUserFlags(u.id, { isVerifiedSeller: e.target.checked }))}
              />
              Проверенный продавец
            </label>
          </div>
        </div>
      ))}
    </div>
  );
}
