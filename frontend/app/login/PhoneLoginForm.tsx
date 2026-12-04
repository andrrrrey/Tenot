'use client';

import { useEffect, useState } from 'react';
import { AuthApiError, requestPhoneCode, verifyPhoneCode } from '@/services/auth';
import { IconPhone, IconLock } from '@/components/Icons';
import { PhoneInput, isCompleteRuPhone } from '@/components/PhoneInput';
import { useT } from '@/i18n/I18nProvider';

type Props = {
  onSuccess: (user: { id: number; role: string } | null) => void;
  onError: (message: string | null) => void;
};

export default function PhoneLoginForm({ onSuccess, onError }: Props) {
  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [codeLength, setCodeLength] = useState(4);
  const [step, setStep] = useState<'phone' | 'code'>('phone');
  const [cooldown, setCooldown] = useState(0);
  const [loading, setLoading] = useState(false);
  const { t } = useT();

  useEffect(() => {
    if (cooldown <= 0) return;
    const timer = setTimeout(() => setCooldown((s) => s - 1), 1000);
    return () => clearTimeout(timer);
  }, [cooldown]);

  const fail = (e: any) => {
    if (e instanceof AuthApiError && e.retryAfter) setCooldown(e.retryAfter);
    onError(e?.message || t('auth.requestFailed'));
  };

  const sendCode = async () => {
    if (!phone.trim()) {
      onError(t('auth.enterPhone'));
      return;
    }
    if (!isCompleteRuPhone(phone)) {
      onError(t('auth.phoneInvalid'));
      return;
    }
    onError(null);
    setLoading(true);
    try {
      const res = await requestPhoneCode(phone);
      setCodeLength(res.codeLength || 4);
      setCooldown(res.retryAfter || 60);
      setStep('code');
      setCode('');
    } catch (e) {
      fail(e);
    } finally {
      setLoading(false);
    }
  };

  const verify = async () => {
    if (!code.trim()) {
      onError(t('auth.enterCode'));
      return;
    }
    onError(null);
    setLoading(true);
    try {
      const res = await verifyPhoneCode(phone, code);
      onSuccess(res.user);
    } catch (e) {
      fail(e);
    } finally {
      setLoading(false);
    }
  };

  const submit = step === 'phone' ? sendCode : verify;

  return (
    <div style={{ display: 'flex', flexDirection: 'column', gap: 14 }}>
      <div>
        <div className="field-label">{t('auth.phone')}</div>
        <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
          <PhoneInput
            className="input"
            value={phone}
            disabled={step === 'code'}
            onChange={setPhone}
            onKeyDown={(e) => e.key === 'Enter' && submit()}
            style={{ paddingLeft: 42 }}
          />
          <div style={{ position: 'absolute', left: 14, color: 'var(--muted-light)', pointerEvents: 'none' }}>
            <IconPhone size={16} strokeWidth={1.6} />
          </div>
        </div>
      </div>

      {step === 'code' && (
        <div>
          <div className="field-label">{t('auth.smsCode')}</div>
          <div style={{ position: 'relative', display: 'flex', alignItems: 'center' }}>
            <input
              className="input"
              placeholder={'•'.repeat(codeLength)}
              inputMode="numeric"
              autoComplete="one-time-code"
              maxLength={codeLength}
              value={code}
              autoFocus
              onChange={(e) => setCode(e.target.value.replace(/\D/g, ''))}
              onKeyDown={(e) => e.key === 'Enter' && submit()}
              style={{ paddingLeft: 42, letterSpacing: 4 }}
            />
            <div style={{ position: 'absolute', left: 14, color: 'var(--muted-light)', pointerEvents: 'none' }}>
              <IconLock size={16} strokeWidth={1.6} />
            </div>
          </div>
          <div style={{ display: 'flex', justifyContent: 'space-between', marginTop: 8, fontSize: 13 }}>
            <button
              type="button"
              className="muted"
              style={{ background: 'none', border: 'none', padding: 0, cursor: 'pointer' }}
              onClick={() => { setStep('phone'); onError(null); }}
            >
              {t('auth.changeNumber')}
            </button>
            <button
              type="button"
              disabled={cooldown > 0 || loading}
              onClick={sendCode}
              style={{
                background: 'none',
                border: 'none',
                padding: 0,
                cursor: cooldown > 0 ? 'default' : 'pointer',
                color: cooldown > 0 ? 'var(--muted)' : 'var(--brand)',
              }}
            >
              {cooldown > 0 ? t('auth.resendIn', { s: cooldown }) : t('auth.resend')}
            </button>
          </div>
        </div>
      )}

      <button
        className="btn primary"
        onClick={submit}
        disabled={loading || (step === 'phone' && cooldown > 0)}
        style={{
          marginTop: 6,
          padding: '13px 20px',
          fontSize: 15,
          borderRadius: 'var(--radius-sm)',
          opacity: loading ? 0.7 : 1,
        }}
      >
        {loading
          ? t('auth.wait')
          : step === 'phone'
            ? cooldown > 0 ? t('auth.getCodeIn', { s: cooldown }) : t('auth.getCode')
            : t('auth.login')}
      </button>
    </div>
  );
}
