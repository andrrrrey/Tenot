"use client";

import { useEffect, useState } from "react";
import { useT } from "@/i18n/I18nProvider";
import type { MessageKey } from "@/i18n/messages/ru";
import {
  emptyLegal,
  normalizeLegal,
  validateLegal,
  type AccountType,
  type LegalField,
  type LegalInput,
  type LegalKind,
} from "@/lib/legal";
import { deleteLegalProfile, getLegalProfile, saveLegalProfile } from "@/services/users";

type FieldDef = { key: LegalField; inputMode?: "numeric" | "email"; maxLength?: number; wide?: boolean; companyOnly?: boolean };

const FIELDS: FieldDef[] = [
  { key: "name", wide: true },
  { key: "inn", inputMode: "numeric", maxLength: 12 },
  { key: "kpp", maxLength: 9, companyOnly: true },
  { key: "ogrn", inputMode: "numeric", maxLength: 15 },
  { key: "legalAddress", wide: true },
  { key: "bankName", wide: true },
  { key: "bik", inputMode: "numeric", maxLength: 9 },
  { key: "bankAccount", inputMode: "numeric", maxLength: 20 },
  { key: "corrAccount", inputMode: "numeric", maxLength: 20 },
  { key: "email", inputMode: "email" },
];

/** Тип аккаунта (частное лицо / компания / ИП) и реквизиты для счетов — п. 2.10. */
export function LegalProfileForm() {
  const { t } = useT();
  const [loading, setLoading] = useState(true);
  const [savedType, setSavedType] = useState<AccountType>("PERSON");
  const [type, setType] = useState<AccountType>("PERSON");
  const [form, setForm] = useState<LegalInput>(emptyLegal("COMPANY"));
  const [errors, setErrors] = useState<LegalField[]>([]);
  const [busy, setBusy] = useState(false);
  const [message, setMessage] = useState<{ ok: boolean; text: string } | null>(null);

  useEffect(() => {
    getLegalProfile()
      .then((r) => {
        setSavedType(r.accountType);
        setType(r.accountType);
        if (r.profile) {
          const kind = r.accountType === "PERSON" ? "COMPANY" : r.accountType;
          setForm({ ...emptyLegal(kind), ...r.profile, kpp: r.profile.kpp ?? "", email: r.profile.email ?? "" });
        }
      })
      .catch(() => {})
      .finally(() => setLoading(false));
  }, []);

  const set = (key: LegalField, value: string) => {
    setForm((f) => ({ ...f, [key]: value }));
    setErrors((e) => e.filter((k) => k !== key));
    setMessage(null);
  };

  const save = async () => {
    if (type === "PERSON") return;
    const data = normalizeLegal({ ...form, kind: type as LegalKind });
    const bad = validateLegal(data);
    setErrors(bad);
    if (bad.length) {
      setMessage({ ok: false, text: t("legal.fixErrors") });
      return;
    }
    setBusy(true);
    try {
      const r = await saveLegalProfile(data);
      setSavedType(r.accountType);
      setMessage({ ok: true, text: t("legal.saved") });
    } catch (e: any) {
      setMessage({ ok: false, text: e.message || t("settings.saveError") });
    } finally {
      setBusy(false);
    }
  };

  const toPerson = async () => {
    if (!confirm(t("legal.toPersonConfirm"))) return;
    setBusy(true);
    try {
      await deleteLegalProfile();
      setSavedType("PERSON");
      setForm(emptyLegal("COMPANY"));
      setMessage({ ok: true, text: t("legal.switchedToPerson") });
    } catch (e: any) {
      setMessage({ ok: false, text: e.message || t("settings.saveError") });
    } finally {
      setBusy(false);
    }
  };

  if (loading) return <div className="muted">{t("common.loading")}</div>;

  const label = (k: LegalField) =>
    t(`legal.field.${k}${k === "name" && type === "ENTREPRENEUR" ? "Ip" : ""}${k === "ogrn" && type === "ENTREPRENEUR" ? "Ip" : ""}` as MessageKey);

  return (
    <div id="legal" style={{ display: "flex", flexDirection: "column", gap: 16 }}>
      <div>
        <div className="field-label">{t("legal.accountType")}</div>
        <div style={{ display: "flex", gap: 8, flexWrap: "wrap" }}>
          {(["PERSON", "COMPANY", "ENTREPRENEUR"] as const).map((k) => (
            <button
              key={k}
              type="button"
              className={type === k ? "btn primary" : "btn"}
              onClick={() => { setType(k); setErrors([]); setMessage(null); }}
              style={{ flex: "1 1 140px", padding: "9px 12px", fontSize: 14, borderRadius: "var(--radius-sm)" }}
            >
              {t(`legal.type.${k}` as MessageKey)}
            </button>
          ))}
        </div>
      </div>

      {message && <div className={`alert ${message.ok ? "success" : "error"}`}>{message.text}</div>}

      {type === "PERSON" ? (
        savedType !== "PERSON" ? (
          <div style={{ display: "flex", flexDirection: "column", gap: 10 }}>
            <div className="muted" style={{ fontSize: 13 }}>{t("legal.toPersonHint")}</div>
            <button className="btn" onClick={toPerson} disabled={busy}>{t("legal.toPerson")}</button>
          </div>
        ) : (
          <div className="muted" style={{ fontSize: 13 }}>{t("legal.personHint")}</div>
        )
      ) : (
        <>
          <div className="muted" style={{ fontSize: 13 }}>{t("legal.invoiceHint")}</div>
          <div className="legal-grid" style={{ display: "grid", gridTemplateColumns: "repeat(auto-fill, minmax(220px, 1fr))", gap: 14 }}>
            {FIELDS.filter((f) => !f.companyOnly || type === "COMPANY").map((f) => {
              const bad = errors.includes(f.key);
              return (
                <label key={f.key} style={{ gridColumn: f.wide ? "1 / -1" : undefined, display: "block" }}>
                  <div className="field-label">
                    {label(f.key)}
                    {f.key !== "email" && " *"}
                  </div>
                  <input
                    className="input"
                    name={f.key}
                    value={(form[f.key] as string) ?? ""}
                    inputMode={f.inputMode}
                    maxLength={f.maxLength ? f.maxLength + 6 : undefined}
                    aria-invalid={bad}
                    style={bad ? { borderColor: "#ef4444" } : undefined}
                    onChange={(e) => set(f.key, e.target.value)}
                  />
                  {bad && <div style={{ color: "#b91c1c", fontSize: 12, marginTop: 4 }}>{t(`legal.err.${f.key}` as MessageKey)}</div>}
                </label>
              );
            })}
          </div>
          <button className="btn primary" onClick={save} disabled={busy} style={{ padding: "12px 22px" }}>
            {busy ? t("common.saving") : t("legal.save")}
          </button>
        </>
      )}
    </div>
  );
}

/** Бейдж «Компания» / «ИП» рядом с именем продавца. */
export function AccountTypeBadge({ type, name }: { type?: AccountType; name?: string | null }) {
  const { t } = useT();
  if (!type || type === "PERSON") return null;
  return (
    <span
      title={name ?? undefined}
      style={{
        display: "inline-flex", alignItems: "center", padding: "2px 8px", borderRadius: 999,
        background: "var(--brand-light)", color: "var(--brand)", fontSize: 11.5, fontWeight: 700, whiteSpace: "nowrap",
      }}
    >
      {t(`legal.badge.${type}` as MessageKey)}
    </span>
  );
}
