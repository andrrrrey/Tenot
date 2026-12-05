'use client';

import { useEffect, useState } from 'react';
import { useRequireRole } from '@/hooks/useRequireRole';
import { adminGetUserLegal, adminGetUsers, adminSetUserRole, type AdminUser } from '@/services/admin';

export default function AdminUsers() {
  const { loading } = useRequireRole(['ADMIN']);
  const [users, setUsers] = useState<AdminUser[]>([]);
  const [legal, setLegal] = useState<Record<number, Record<string, string | null> | null>>({});

  useEffect(() => {
    adminGetUsers().then(setUsers);
  }, []);

  const setRole = async (id: number, role: AdminUser['role']) => {
    const updated = await adminSetUserRole(id, role);
    setUsers((prev) => prev.map((u) => (u.id === id ? { ...u, ...updated } : u)));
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
      {users.map((u) => (
        <div key={u.id} className="card" style={{ padding: 12, marginBottom: 10 }}>
          <div><b>{u.email || u.phone || `#${u.id}`}</b></div>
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
          <div style={{ marginTop: 8 }}>
            <button className="btn" onClick={() => setRole(u.id, 'USER')}>Пользователь</button>{' '}
            <button className="btn" onClick={() => setRole(u.id, 'ADMIN')}>Администратор</button>
          </div>
        </div>
      ))}
    </div>
  );
}
