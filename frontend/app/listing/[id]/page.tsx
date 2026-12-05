'use client';

import { useEffect, useState } from 'react';
import { useParams, useRouter } from 'next/navigation';
import Link from 'next/link';
import { getListing, getFavoritesCount, registerListingView, updateListing, type Listing } from '@/services/listings';
import { useMe } from '@/hooks/useMe';
import { addFavorite, removeFavorite, getFavorites } from '@/services/favorites';
import { MediaGallery } from '@/components/MediaGallery';
import dynamic from 'next/dynamic';
import { LazyMount } from '@/components/LazyMount';
import {
  IconHeart,
  IconPhone,
  IconMessage,
  IconMapPin,
  IconArrowLeft,
} from '@/components/Icons';
import { openChatForListing } from '@/components/ChatWidget';
import { ListingStats } from '@/components/ListingStats';
import { useT } from '@/i18n/I18nProvider';
import { categoryName, fieldLabel, formatDate, formatNumber, formatPhone, formatPrice, optionLabel } from '@/lib/format';
import { AccountTypeBadge } from '@/components/LegalProfileForm';
import { VerifiedBadge } from '@/components/VerifiedBadge';
import { TranslateButton, useListingTranslation } from '@/components/ListingTranslation';
import { RealEstateTour } from '@/components/RealEstateTour';

// 360°-модули — отдельные чанки: грузятся, только когда блок приближается к экрану (п. 2.13)
const Spin360Viewer = dynamic(() => import('@/components/Spin360Viewer').then((m) => m.Spin360Viewer), {
  ssr: false,
  loading: () => <div className="spin360" />,
});
const Panorama360 = dynamic(() => import('@/components/Panorama360').then((m) => m.Panorama360), {
  ssr: false,
  loading: () => <div className="pano360" />,
});

export default function ListingPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const { user } = useMe();
  const [listing, setListing] = useState<Listing | null>(null);
  const [fav, setFav] = useState(false);
  const [favCount, setFavCount] = useState(0);
  const [showPhone, setShowPhone] = useState(false);
  const [publishing, setPublishing] = useState(false);
  const { t, locale } = useT();
  const tr = useListingTranslation(listing);

  useEffect(() => {
    getListing(Number(id)).then((l) => {
      setListing(l);
      setFavCount(getFavoritesCount(l));
    });
    registerListingView(Number(id)).then((res) => {
      if (res) setListing((prev) => (prev ? { ...prev, viewsCount: res.viewsCount } : prev));
    });
  }, [id]);

  useEffect(() => {
    if (!user || !listing) return;
    getFavorites()
      .then((items) => setFav(items.some((f) => f.listingId === listing.id)))
      .catch(() => {});
  }, [user, listing]);

  if (!listing) {
    return (
      <div className="card" style={{ textAlign: "center", padding: 48 }}>
        <div className="muted">{t("common.loading")}</div>
      </div>
    );
  }

  const listingOwnerId = listing.user?.id;
  const cityLabel = listing.allCities ? t('common.allCities') : listing.city?.name;
  const spinPreview = listing.has360 ? listing.media360?.find((m) => m.kind === 'spin')?.previewUrl : undefined;
  const interiorPreview = listing.hasInterior
    ? listing.media360?.find((m) => m.kind === 'interior')?.previewUrl
    : undefined;
  const sellerName = listing.user?.name || t('listing.seller');
  const sellerPhone = listing.user?.phone ? formatPhone(listing.user.phone) : undefined;
  const sellerInitials = sellerName
    .split(' ')
    .map((w) => w[0])
    .join('')
    .slice(0, 2)
    .toUpperCase();

  const toggleFav = async () => {
    if (!user) {
      router.push('/login');
      return;
    }
    if (fav) {
      await removeFavorite(listing.id);
      setFav(false);
      setFavCount((c) => Math.max(0, c - 1));
    } else {
      await addFavorite(listing.id);
      setFav(true);
      setFavCount((c) => c + 1);
    }
  };

  const handleChat = () => {
    if (!user) { router.push('/login'); return; }
    if (typeof window !== 'undefined' && window.innerWidth <= 768) {
      router.push(`/chat?listingId=${listing.id}&receiverId=${listingOwnerId}`);
    } else {
      openChatForListing(listing.id, listingOwnerId!, sellerName, listing.title);
    }
  };

  const attributeValue = (attribute: NonNullable<Listing['attributes']>[number]) => {
    if (attribute.numberValue !== null && attribute.numberValue !== undefined) return formatNumber(attribute.numberValue, locale);
    if (attribute.booleanValue !== null && attribute.booleanValue !== undefined) return attribute.booleanValue ? t('common.yes') : t('common.no');
    if (attribute.textValue) return optionLabel(attribute.field, attribute.textValue, locale);
    if (attribute.jsonValue?.length) return attribute.jsonValue.map((v) => optionLabel(attribute.field, v, locale)).join(', ');
    return '—';
  };

  return (
    <div>
      <style>{`
        @media (max-width: 768px) {
          .listing-card-inner { padding: 12px !important; overflow: hidden; }
          .listing-price { font-size: 22px !important; }
          .listing-aside { display: none !important; }
          .listing-main {
            padding-bottom: calc(60px + env(safe-area-inset-bottom, 0px) + 80px) !important;
            max-width: 100%;
            overflow: hidden;
          }
          .listing-back-btn { padding: 6px 10px !important; font-size: 12px !important; margin-bottom: 10px !important; }
        }
        .listing-mobile-bar { display: none; }
        @media (max-width: 768px) {
          .listing-mobile-bar {
            display: flex;
            position: fixed;
            bottom: calc(60px + env(safe-area-inset-bottom, 0px) + 8px);
            left: 0;
            right: 0;
            padding: 10px 16px;
            gap: 10px;
            background: rgba(248, 249, 251, 0.98);
            border-top: 1px solid rgba(0, 0, 0, 0.07);
            box-shadow: 0 -2px 12px rgba(0,0,0,0.07);
            z-index: 150;
          }
        }
      `}</style>
      {/* Back button */}
      <button
        onClick={() => router.back()}
        className="btn listing-back-btn"
        style={{
          marginBottom: 20,
          gap: 8,
          padding: "8px 14px",
          fontSize: 13,
        }}
      >
        <IconArrowLeft size={15} strokeWidth={2} />
        {t('common.back')}
      </button>

      <div className="grid">
        {/* Main content */}
        <div className="listing-main" style={{ gridColumn: 'span 8' }}>
          <div className="card listing-card-inner" style={{ padding: '20px' }}>
            {/* Media gallery */}
            <MediaGallery media={listing.images ?? []} />

            {/* 360°-вращение: кадры грузятся только после нажатия */}
            {spinPreview && (
              <div style={{ marginTop: 16 }}>
                <LazyMount placeholder={<div className="spin360" />}>
                  <Spin360Viewer listingId={listing.id} previewUrl={spinPreview} />
                </LazyMount>
              </div>
            )}

            {/* Панорама салона: библиотека просмотра и сама панорама грузятся только после нажатия */}
            {interiorPreview && (
              <div style={{ marginTop: 16 }}>
                <LazyMount placeholder={<div className="pano360" />}>
                  <Panorama360 listingId={listing.id} previewUrl={interiorPreview} />
                </LazyMount>
              </div>
            )}

            {/* 360°-тур по недвижимости: план с точками комнат и панорамы */}
            {listing.hasTour && (
              <div style={{ marginTop: 16 }}>
                <LazyMount placeholder={<div style={{ minHeight: 160 }} />}>
                  <RealEstateTour listingId={listing.id} />
                </LazyMount>
              </div>
            )}

            {/* Title & meta */}
            <div style={{ marginTop: 20 }}>
              <h1 className="h2" style={{ marginBottom: 6 }}>{tr.title}</h1>

              {(listing.category?.name || cityLabel) && (
                <div
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    gap: 8,
                    flexWrap: 'wrap',
                    marginTop: 8,
                  }}
                >
                  {cityLabel && (
                    <span
                      style={{
                        display: 'flex',
                        alignItems: 'center',
                        gap: 4,
                        fontSize: 13,
                        color: 'var(--muted)',
                        fontWeight: 500,
                        background: 'rgba(0,0,0,0.04)',
                        padding: '4px 10px',
                        borderRadius: 999,
                      }}
                    >
                      <IconMapPin size={12} strokeWidth={2} />
                      {cityLabel}
                    </span>
                  )}
                  {listing.category?.name && (
                    <span
                      style={{
                        fontSize: 13,
                        color: 'var(--muted)',
                        fontWeight: 500,
                        background: 'rgba(0,0,0,0.04)',
                        padding: '4px 10px',
                        borderRadius: 999,
                      }}
                    >
                      {categoryName(listing.category, locale)}
                    </span>
                  )}
                </div>
              )}
            </div>

            {/* Price */}
            <div
              className="listing-price"
              style={{
                marginTop: 20,
                fontSize: 32,
                fontWeight: 800,
                color: 'var(--price)',
                letterSpacing: '-0.03em',
              }}
            >
              {formatPrice(listing.price, locale)}
            </div>

            {/* Favorite */}
            {user && (
              <div style={{ marginTop: 14 }}>
                <button
                  className="btn"
                  onClick={toggleFav}
                  style={{
                    borderColor: fav ? 'rgba(239,68,68,0.3)' : undefined,
                    color: fav ? '#ef4444' : undefined,
                    background: fav ? 'rgba(239,68,68,0.06)' : undefined,
                    gap: 8,
                  }}
                >
                  <IconHeart size={16} filled={fav} color={fav ? '#ef4444' : 'currentColor'} strokeWidth={2} />
                  {fav ? t('card.removeFav') : t('card.addFav')}
                </button>
              </div>
            )}

            <hr style={{ margin: '20px 0' }} />

            {/* Description */}
            <div>
              <div
                style={{
                  fontWeight: 700,
                  fontSize: 15,
                  marginBottom: 12,
                  color: 'var(--text)',
                }}
              >
                {t('listing.description')}
              </div>
              <div style={{ marginBottom: 12 }}>
                <TranslateButton tr={tr} />
              </div>
              <p
                style={{
                  margin: 0,
                  lineHeight: 1.7,
                  whiteSpace: 'pre-wrap',
                  fontSize: 14,
                  color: 'var(--muted)',
                }}
              >
                {tr.description}
              </p>
            </div>

            {!!listing.attributes?.length && (
              <div style={{ marginTop: 22, paddingTop: 18, borderTop: '1px solid var(--line-solid)' }}>
                <div style={{ fontWeight: 700, fontSize: 15, marginBottom: 12 }}>{t('fields.title')}</div>
                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(190px, 1fr))', gap: 10 }}>
                  {listing.attributes.map((attribute) => (
                    <div key={attribute.id} style={{ padding: '10px 12px', borderRadius: 10, background: 'var(--soft-solid)' }}>
                      <div className="muted" style={{ fontSize: 11 }}>{fieldLabel(attribute.field, locale)}</div>
                      <div style={{ marginTop: 3, fontWeight: 600, fontSize: 14 }}>
                        {attributeValue(attribute)}{attribute.field.unit ? ` ${attribute.field.unit}` : ''}
                      </div>
                    </div>
                  ))}
                </div>
              </div>
            )}

            <div
              className="muted"
              style={{
                marginTop: 20,
                fontSize: 12,
                paddingTop: 16,
                borderTop: '1px solid var(--line-solid)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: 12,
                flexWrap: 'wrap',
              }}
            >
              <span>
                {t('listing.published')}{' '}
                {formatDate(listing.createdAt, { year: 'numeric', month: 'long', day: 'numeric' }, locale)}
              </span>
              <ListingStats listing={listing} favoritesCount={favCount} />
            </div>
          </div>
        </div>

        {/* Seller sidebar */}
        <aside className="listing-aside" style={{ gridColumn: 'span 4' }}>
          <div
            className="card"
            style={{
              position: 'sticky',
              top: 80,
              padding: '22px 22px',
              display: 'flex',
              flexDirection: 'column',
              gap: 16,
            }}
          >
            <div style={{ fontWeight: 700, fontSize: 15 }}>{t('listing.seller')}</div>

            {/* Avatar + name — clickable link to public profile */}
            <Link
              href={`/profile/${listing.user?.id}`}
              style={{ display: 'flex', alignItems: 'center', gap: 12, textDecoration: 'none', color: 'inherit' }}
            >
              {listing.user?.avatarUrl ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img
                  src={listing.user.avatarUrl}
                  alt={sellerName}
                  style={{
                    width: 48,
                    height: 48,
                    borderRadius: '50%',
                    objectFit: 'cover',
                    border: '2px solid rgba(255,255,255,0.9)',
                    boxShadow: '0 4px 12px rgba(0,0,0,0.1)',
                    flexShrink: 0,
                  }}
                />
              ) : (
                <div
                  style={{
                    width: 48,
                    height: 48,
                    borderRadius: '50%',
                    background: 'var(--brand)',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    color: '#fff',
                    fontSize: 16,
                    fontWeight: 700,
                    flexShrink: 0,
                    boxShadow: '0 4px 12px var(--brand-glow)',
                  }}
                >
                  {sellerInitials}
                </div>
              )}
              <div>
                <div style={{ fontWeight: 600, fontSize: 15, display: 'flex', alignItems: 'center', gap: 6, flexWrap: 'wrap' }}>
                  {sellerName}
                  <AccountTypeBadge type={listing.user?.accountType} />
                  <VerifiedBadge verified={listing.user?.isVerifiedSeller} />
                </div>
                <div className="muted" style={{ fontSize: 12, marginTop: 2 }}>
                  {listing.user?.legalProfile?.name || t('listing.seller')}
                </div>
              </div>
            </Link>

            {/* Phone */}
            {sellerPhone && (
              showPhone ? (
                <a
                  href={`tel:${sellerPhone}`}
                  className="btn primary"
                  style={{ textDecoration: 'none', gap: 8, justifyContent: 'center' }}
                >
                  <IconPhone size={16} strokeWidth={1.8} />
                  {sellerPhone}
                </a>
              ) : (
                <button
                  className="btn primary"
                  onClick={() => setShowPhone(true)}
                  style={{ gap: 8 }}
                >
                  <IconPhone size={16} strokeWidth={1.8} />
                  <span style={{ letterSpacing: 0 }}>
                    {sellerPhone.slice(0, 6)}
                    <span style={{ filter: 'blur(5px)', userSelect: 'none' }}>
                      {sellerPhone.slice(6)}
                    </span>
                  </span>
                  &nbsp;{t('listing.show')}
                </button>
              )
            )}

            {/* Chat */}
            {(!user || user.id !== listingOwnerId) && (
              <button
                className="btn primary"
                onClick={handleChat}
                style={{ gap: 8 }}
              >
                <IconMessage size={16} strokeWidth={1.8} />
                {t('listing.writeChat')}
              </button>
            )}

            {user && user.id === listingOwnerId && listing.status === 'DRAFT' && (
              <button
                className="btn primary"
                disabled={publishing}
                onClick={async () => {
                  if (!confirm(t('listing.confirmPublishDraft'))) return;
                  setPublishing(true);
                  try {
                    const updated = await updateListing(listing.id, { status: 'PUBLISHED' });
                    setListing((prev) => (prev ? { ...prev, ...updated } : prev));
                  } catch (e: any) {
                    alert(e?.message || t('listing.publishError'));
                  } finally {
                    setPublishing(false);
                  }
                }}
              >
                {publishing ? t('listing.publishing') : t('listing.publishDraft')}
              </button>
            )}

            {user && user.id === listingOwnerId && (
              <Link
                className="btn"
                href={`/edit/${listing.id}`}
                style={{ gap: 8, justifyContent: 'center' }}
              >
                {t('listing.editListing')}
              </Link>
            )}
          </div>
        </aside>
      </div>

      {/* Mobile sticky action bar (shown above bottom nav on mobile) */}
      {(!user || user.id !== listingOwnerId) && (
        <div className="listing-mobile-bar">
          {sellerPhone && (
            <a
              href={`tel:${sellerPhone}`}
              className="btn primary"
              style={{ flex: 1, textDecoration: 'none', gap: 8, justifyContent: 'center' }}
            >
              <IconPhone size={16} strokeWidth={1.8} />
              {t('listing.call')}
            </a>
          )}
          <button
            className="btn primary"
            onClick={handleChat}
            style={{ flex: 1, gap: 8 }}
          >
            <IconMessage size={16} strokeWidth={1.8} />
            {t('listing.write')}
          </button>
        </div>
      )}
    </div>
  );
}
