"use client";

import { useState, useEffect } from "react";
import Link from "next/link";
import { useMe } from "@/hooks/useMe";
import { useRouter } from "next/navigation";
import { getMyProfile, updateMyProfile } from "@/services/users";
import { CitySearchPopup } from "@/components/CitySearchPopup";
import { IconArrowLeft, IconSettings, IconUser, IconPhone, IconMapPin, IconCheck } from "@/components/Icons";
import { useT } from "@/i18n/I18nProvider";
import { PhoneInput, isCompleteRuPhone } from "@/components/PhoneInput";
import { LanguageSwitch } from "@/components/LanguageSwitch";
import { LegalProfileForm } from "@/components/LegalProfileForm";

export default function SettingsPage() {
  const router = useRouter();
  const { user: apiUser, loading } = useMe();

  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [cityId, setCityId] = useState<string>("");
  const [cityName, setCityName] = useState<string>("");
  const [saved, setSaved] = useState(false);
  const [saving, setSaving] = useState(false);
  const [profileLoading, setProfileLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const { t } = useT();

  useEffect(() => {
    if (!loading && !apiUser) {
      router.push("/login");
    }
  }, [loading, apiUser, router]);

  useEffect(() => {
    if (!apiUser) return;
    setProfileLoading(true);
    getMyProfile()
      .then((profile) => {
        setName(profile.name || "");
        setPhone(profile.phone || "");
        setCityId(profile.cityId ? String(profile.cityId) : "");
        setCityName(profile.city?.name || "");
      })
      .catch(() => {})
      .finally(() => setProfileLoading(false));
  }, [apiUser]);

  const handleSave = async () => {
    if (phone && !isCompleteRuPhone(phone)) {
      setError(t("auth.phoneInvalid"));
      return;
    }
    setSaving(true);
    setError(null);
    try {
      await updateMyProfile({
        name: name.trim(),
        phone,
        cityId: cityId ? Number(cityId) : null,
      });
      setSaved(true);
      setTimeout(() => setSaved(false), 3000);
    } catch (e: any) {
      setError(e.message || t("settings.saveError"));
    } finally {
      setSaving(false);
    }
  };

  if (loading || profileLoading) {
    return (
      <div className="card" style={{ textAlign: "center", padding: 48 }}>
        <div className="muted">{t("common.loading")}</div>
      </div>
    );
  }

  if (!apiUser) return null;

  const role = apiUser.role;
  const roleLabel = role === "ADMIN" ? t("role.ADMIN") : t("role.USER");

  return (
    <div className="grid">
      <section style={{ gridColumn: "span 8" }}>
        <div className="card" style={{ padding: "28px 28px" }}>
          {/* Header */}
          <div style={{ display: "flex", alignItems: "center", gap: 12, marginBottom: 24 }}>
            <div
              style={{
                width: 44,
                height: 44,
                borderRadius: 14,
                background: "var(--brand-light)",
                display: "flex",
                alignItems: "center",
                justifyContent: "center",
                color: "var(--brand)",
                flexShrink: 0,
              }}
            >
              <IconSettings size={20} strokeWidth={1.8} />
            </div>
            <div>
              <div className="h2">{t("settings.title")}</div>
              <div className="muted" style={{ fontSize: 13, marginTop: 2 }}>
                {t("settings.role")} <strong style={{ color: "var(--text)" }}>{roleLabel}</strong>
              </div>
            </div>
          </div>

          {saved && (
            <div className="alert success" style={{ marginBottom: 20, display: "flex", alignItems: "center", gap: 8 }}>
              <IconCheck size={16} strokeWidth={2.2} color="#065f46" />
              {t("settings.saved")}
            </div>
          )}

          {error && (
            <div className="alert error" style={{ marginBottom: 20 }}>
              {error}
            </div>
          )}

          <div style={{ display: "flex", flexDirection: "column", gap: 18 }}>
            <div>
              <div className="field-label" style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <IconUser size={13} strokeWidth={1.8} />
                {t("settings.name")}
              </div>
              <input
                className="input"
                value={name}
                onChange={(e) => setName(e.target.value)}
                placeholder={t("settings.namePlaceholder")}
              />
            </div>

            <div>
              <div className="field-label" style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <IconPhone size={13} strokeWidth={1.8} />
                {t("auth.phone")}
              </div>
              <PhoneInput className="input" value={phone} onChange={setPhone} />
            </div>

            <div>
              <div className="field-label" style={{ display: "flex", alignItems: "center", gap: 6 }}>
                <IconMapPin size={13} strokeWidth={1.8} />
                {t("settings.city")}
              </div>
              <CitySearchPopup
                value={cityId}
                selectedName={cityName}
                onChange={(id, name) => { setCityId(id); setCityName(name); }}
                placeholder={t("settings.notSelected")}
              />
            </div>

            <div
              style={{
                padding: "12px 16px",
                background: "rgba(37,99,235,0.06)",
                border: "1px solid rgba(37,99,235,0.12)",
                borderRadius: "var(--radius-sm)",
                fontSize: 13,
                color: "var(--muted)",
              }}
            >
              {t("settings.contactHint")}
            </div>

            <div>
              <div className="field-label">{t("settings.language")}</div>
              <LanguageSwitch />
            </div>

            <button
              className="btn primary"
              onClick={handleSave}
              disabled={saving}
              style={{ padding: "13px 24px", fontSize: 15, opacity: saving ? 0.7 : 1 }}
            >
              {saving ? t("common.saving") : t("form.saveChanges")}
            </button>
          </div>
        </div>

        <div className="card" style={{ padding: "28px 28px", marginTop: 16 }}>
          <div className="h2" style={{ marginBottom: 16 }}>{t("legal.title")}</div>
          <LegalProfileForm />
        </div>
      </section>

      <aside style={{ gridColumn: "span 4" }}>
        <div
          className="card"
          style={{
            background: "rgba(255,255,255,0.55)",
            padding: "22px 22px",
          }}
        >
          <div className="h2" style={{ marginBottom: 14 }}>{t("settings.nav")}</div>
          <Link
            className="btn"
            href="/me"
            style={{ justifyContent: "flex-start", gap: 8 }}
          >
            <IconArrowLeft size={16} strokeWidth={1.8} />
            {t("settings.backToCabinet")}
          </Link>
        </div>
      </aside>
    </div>
  );
}
