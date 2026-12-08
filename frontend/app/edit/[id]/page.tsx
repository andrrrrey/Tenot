"use client";

import { useEffect, useMemo, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import { useRequireRole } from "@/hooks/useRequireRole";
import {
  getListing,
  updateListing,
  uploadListingMedia,
  deleteListingMedia,
  setListingCover,
  type ListingImage,
  type ListingAttributeValue,
} from "@/services/listings";
import { getCategories, type Category } from "@/services/categories";
import { getCarMakes, getCarModels, type CarMake, type CarModel } from "@/services/car-makes";
import { CitySearchPopup } from "@/components/CitySearchPopup";
import { MediaUpload, type ExistingMedia, type NewMediaFile } from "@/components/MediaUpload";
import { CategorySelect } from "@/components/CategorySelect";
import { DynamicAttributeFields } from "@/components/DynamicCategoryFields";
import { categoryHasAutoProfile, categoryHasRealEstateProfile, categoryIsTransport } from "@/lib/categoryTree";
import { TourEditor } from "@/components/TourEditor";
import { useT } from "@/i18n/I18nProvider";

export default function EditPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const { user, loading: authLoading } = useRequireRole(["USER", "ADMIN"]);
  const { t } = useT();

  const [categories, setCategories] = useState<Category[]>([]);
  const [categoryId, setCategoryId] = useState<string>("");
  const [cityId, setCityId] = useState<string>("");
  const [allCities, setAllCities] = useState(false);
  const [cityName, setCityName] = useState<string>("");
  const isAdmin = user?.role === "ADMIN";
  const [title, setTitle] = useState("");
  const [price, setPrice] = useState("");
  const [description, setDescription] = useState("");
  const [attributes, setAttributes] = useState<Record<string, ListingAttributeValue>>({});

  // Car fields
  const [carMakes, setCarMakes] = useState<CarMake[]>([]);
  const [carModels, setCarModels] = useState<CarModel[]>([]);
  const [carMakeId, setCarMakeId] = useState<string>("");
  const [carModelId, setCarModelId] = useState<string>("");
  const [carYear, setCarYear] = useState<string>("");
  // Tracks whether the listing was loaded (so we can pre-populate car fields)
  const [listingLoaded, setListingLoaded] = useState(false);

  // Media state
  const [existingMedia, setExistingMedia] = useState<ExistingMedia[]>([]);
  const [deletedIds, setDeletedIds] = useState<number[]>([]);
  const [newFiles, setNewFiles] = useState<NewMediaFile[]>([]);
  const [newCoverIndex, setNewCoverIndex] = useState<number | null>(null);
  // Track if user explicitly changed the cover of an existing item
  const [pendingCoverId, setPendingCoverId] = useState<number | null>(null);

  const [initialLoading, setInitialLoading] = useState(true);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [isDraft, setIsDraft] = useState(false);

  useEffect(() => {
    getCategories()
      .then(setCategories)
      .catch(() => setCategories([]));
    getCarMakes().then(setCarMakes).catch(() => setCarMakes([]));
  }, []);

  useEffect(() => {
    if (!user) return;
    getListing(Number(id))
      .then((listing) => {
        if (!listing) {
          setError(t("form.notFound"));
          return;
        }
        if (listing.user.id !== user.id) {
          setError(t("form.notOwner"));
          return;
        }
        setIsDraft(listing.status === "DRAFT");
        setTitle(listing.title === "Черновик" && listing.status === "DRAFT" ? "" : listing.title);
        setPrice(listing.price > 0 ? String(listing.price) : "");
        setDescription(listing.description.trim());
        setCategoryId(String(listing.category.id));
        setCityId(listing.cityId ? String(listing.cityId) : "");
        setCityName(listing.city?.name || "");
        setAllCities(!!listing.allCities);
        if (listing.carMakeId) setCarMakeId(String(listing.carMakeId));
        if (listing.carModelId) setCarModelId(String(listing.carModelId));
        if (listing.carYear) setCarYear(String(listing.carYear));
        setAttributes(Object.fromEntries((listing.attributes || []).map((attribute) => [
          String(attribute.categoryFieldId),
          attribute.numberValue ?? attribute.booleanValue ?? attribute.textValue ?? attribute.jsonValue ?? null,
        ])));
        setExistingMedia(
          listing.images.map((img: ListingImage) => ({
            id: img.id,
            url: img.url,
            type: img.type,
            isCover: img.isCover,
          }))
        );
        setListingLoaded(true);
      })
      .catch(() => setError(t("form.loadError")))
      .finally(() => setInitialLoading(false));
  }, [id, user]);

  // Load models when make changes (skip resetting carModelId on initial load)
  const [initialMakeLoad, setInitialMakeLoad] = useState(true);
  useEffect(() => {
    if (carMakeId) {
      getCarModels(Number(carMakeId))
        .then(setCarModels)
        .catch(() => setCarModels([]));
      if (!initialMakeLoad) {
        setCarModelId("");
      }
    } else {
      setCarModels([]);
      if (!initialMakeLoad) {
        setCarModelId("");
      }
    }
    if (listingLoaded) {
      setInitialMakeLoad(false);
    }
  }, [carMakeId, listingLoaded]);

  // Check if selected category has car filter
  const selectedCategoryHasCarFilter = useMemo(() => {
    return !!categoryId && categoryHasAutoProfile(categories, Number(categoryId));
  }, [categoryId, categories]);
  const isRealEstate = !!categoryId && categoryHasRealEstateProfile(categories, Number(categoryId));
  const isTransport = !!categoryId && categoryIsTransport(categories, Number(categoryId));

  const canSave = useMemo(() => {
    return (
      title.trim().length >= 3 &&
      Number(price) > 0 &&
      description.trim().length >= 10 &&
      categoryId
    );
  }, [title, price, description, categoryId]);

  // ── Media handlers ──────────────────────────────────────────────────────────

  const handleAddFiles = (files: NewMediaFile[]) => {
    setNewFiles((prev) => {
      const updated = [...prev, ...files];
      if (newCoverIndex === null && pendingCoverId === null) {
        const hasCover = existingMedia.some((m) => m.isCover && !deletedIds.includes(m.id));
        if (!hasCover) {
          const firstImgIdx = updated.findIndex((f) => f.type === "image");
          if (firstImgIdx !== -1) setNewCoverIndex(firstImgIdx);
        }
      }
      return updated;
    });
  };

  const handleRemoveExisting = (mediaId: number) => {
    setDeletedIds((prev) => [...prev, mediaId]);
    setExistingMedia((prev) =>
      prev.map((m) => (m.id === mediaId ? { ...m, isCover: false } : m))
    );

    // If we removed the cover, reassign
    const removed = existingMedia.find((m) => m.id === mediaId);
    if (removed?.isCover) {
      setPendingCoverId(null);
      const nextImage = existingMedia.find(
        (m) => m.id !== mediaId && m.type === "image" && !deletedIds.includes(m.id)
      );
      if (nextImage) {
        setPendingCoverId(nextImage.id);
        setExistingMedia((prev) =>
          prev.map((m) => ({ ...m, isCover: m.id === nextImage.id }))
        );
      } else {
        const firstNewImg = newFiles.findIndex((f) => f.type === "image");
        setNewCoverIndex(firstNewImg === -1 ? null : firstNewImg);
      }
    }

    if (pendingCoverId === mediaId) setPendingCoverId(null);
  };

  const handleRemoveNew = (index: number) => {
    setNewFiles((prev) => {
      const updated = prev.filter((_, i) => i !== index);
      if (newCoverIndex === index) {
        const hasCover = existingMedia.some((m) => m.isCover && !deletedIds.includes(m.id));
        if (!hasCover) {
          const firstImgIdx = updated.findIndex((f) => f.type === "image");
          setNewCoverIndex(firstImgIdx === -1 ? null : firstImgIdx);
        } else {
          setNewCoverIndex(null);
        }
      } else if (newCoverIndex !== null && newCoverIndex > index) {
        setNewCoverIndex(newCoverIndex - 1);
      }
      return updated;
    });
  };

  const handleSetCoverExisting = (mediaId: number) => {
    setExistingMedia((prev) =>
      prev.map((m) => ({ ...m, isCover: m.id === mediaId }))
    );
    setPendingCoverId(mediaId);
    setNewCoverIndex(null);
  };

  const handleSetCoverNew = (index: number) => {
    setNewCoverIndex(index);
    setExistingMedia((prev) => prev.map((m) => ({ ...m, isCover: false })));
    setPendingCoverId(null);
  };

  // ── Submit ──────────────────────────────────────────────────────────────────

  const handleSubmit = async (publish = false) => {
    if (!canSave) return;

    setSubmitting(true);
    setError(null);

    try {
      // 1. Update listing fields
      await updateListing(Number(id), {
        title: title.trim(),
        description: description.trim(),
        price: Number(price),
        categoryId: Number(categoryId),
        cityId: !allCities && cityId ? Number(cityId) : null,
        ...(isAdmin ? { allCities } : {}),
        carMakeId: selectedCategoryHasCarFilter && carMakeId ? Number(carMakeId) : null,
        carModelId: selectedCategoryHasCarFilter && carModelId ? Number(carModelId) : null,
        carYear: selectedCategoryHasCarFilter && carYear ? Number(carYear) : null,
        attributes,
        ...(publish ? { status: "PUBLISHED" as const } : {}),
      });

      // 2. Delete removed media
      for (const mediaId of deletedIds) {
        await deleteListingMedia(Number(id), mediaId);
      }

      // 3. Upload new files
      if (newFiles.length > 0) {
        await uploadListingMedia(
          Number(id),
          newFiles.map((f) => f.file),
          newCoverIndex !== null ? newCoverIndex : undefined,
        );
      }

      // 4. Set new cover on existing image if changed
      if (pendingCoverId !== null && !deletedIds.includes(pendingCoverId)) {
        await setListingCover(Number(id), pendingCoverId);
      }

      router.push(isDraft && !publish ? "/me/drafts" : "/me/items");
    } catch (e: any) {
      setError(e.message || t("form.saveError"));
    } finally {
      setSubmitting(false);
    }
  };

  if (authLoading || initialLoading) {
    return (
      <div style={{ margin: "40px 0", padding: "0 16px" }}>
        <div className="card" style={{ textAlign: "center", padding: 40 }}>
          {t("common.loading")}
        </div>
      </div>
    );
  }

  if (!user) {
    return null;
  }

  // Filter out deleted items from view
  const visibleExistingMedia = existingMedia.filter(
    (m) => !deletedIds.includes(m.id)
  );

  return (
    <div>
      {/* Header */}
      <div style={{ marginBottom: 24 }}>
        <h1 className="h2" style={{ marginBottom: 4 }}>
          {isDraft ? t("form.editDraft") : t("form.editListing")}
        </h1>
        <p className="muted" style={{ margin: 0, fontSize: 14 }}>
          {t("form.changeInfo")}
        </p>
      </div>

      {error && (
        <div
          className="card"
          style={{
            marginBottom: 16,
            color: "#dc2626",
            background: "#fef2f2",
            borderColor: "#fecaca",
          }}
        >
          {error}
        </div>
      )}

      {/* Form */}
      <div className="card" style={{ padding: 24 }}>
        <div
          style={{
            display: "flex",
            flexDirection: "column",
            gap: 20,
          }}
        >
          {/* Category */}
          <div>
            <label
              className="muted"
              style={{
                display: "block",
                fontSize: 13,
                fontWeight: 600,
                marginBottom: 8,
              }}
            >
              {t("form.category")}
            </label>
            <CategorySelect categories={categories} value={categoryId} onChange={(value) => {
              setCategoryId(value);
              setAttributes({});
            }} />
          </div>

          <DynamicAttributeFields categoryId={categoryId} values={attributes} onChange={setAttributes} />

          {/* Car fields — shown when category has hasCarFilter */}
          {selectedCategoryHasCarFilter && (
            <div
              style={{
                background: "rgba(37,99,235,0.04)",
                border: "1px solid rgba(37,99,235,0.12)",
                borderRadius: "var(--radius-lg)",
                padding: "18px 20px",
                display: "flex",
                flexDirection: "column",
                gap: 16,
              }}
            >
              <div style={{ fontWeight: 700, fontSize: 13, color: "var(--brand)", textTransform: "uppercase", letterSpacing: "0.05em" }}>
                {t("form.carParams")}
              </div>

              <div>
                <div className="field-label">{t("form.make")}</div>
                <select
                  value={carMakeId}
                  onChange={(e) => setCarMakeId(e.target.value)}
                  style={{ padding: "12px 14px" }}
                >
                  <option value="">{t("form.selectMake")}</option>
                  {carMakes.map((m) => (
                    <option key={m.id} value={m.id}>{m.name}</option>
                  ))}
                </select>
              </div>

              <div>
                <div className="field-label">{t("form.model")}</div>
                <select
                  value={carModelId}
                  onChange={(e) => setCarModelId(e.target.value)}
                  disabled={!carMakeId}
                  style={{ padding: "12px 14px" }}
                >
                  <option value="">{t("form.selectModel")}</option>
                  {carModels.map((m) => (
                    <option key={m.id} value={m.id}>
                      {m.name}{m.generation ? ` (${m.generation})` : ""}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <div className="field-label">{t("form.year")}</div>
                <input
                  type="number"
                  placeholder={t("form.yearPlaceholder")}
                  min={1900}
                  max={new Date().getFullYear()}
                  value={carYear}
                  onChange={(e) => setCarYear(e.target.value)}
                  style={{ padding: "12px 14px" }}
                />
              </div>
            </div>
          )}

          {/* City */}
          <div>
            <label
              className="muted"
              style={{
                display: "block",
                fontSize: 13,
                fontWeight: 600,
                marginBottom: 8,
              }}
            >
              {t("form.city")}
            </label>
            {!allCities && (
              <CitySearchPopup
                value={cityId}
                selectedName={cityName}
                onChange={(id, name) => { setCityId(id); setCityName(name); }}
                placeholder={t("city.select")}
              />
            )}
            {isAdmin && (
              <label style={{ display: "flex", alignItems: "center", gap: 8, marginTop: 10, fontSize: 14, cursor: "pointer" }}>
                <input
                  type="checkbox"
                  checked={allCities}
                  onChange={(e) => setAllCities(e.target.checked)}
                />
                {t("form.allCities")}
              </label>
            )}
          </div>

          {/* Title */}
          <div>
            <label
              className="muted"
              style={{
                display: "block",
                fontSize: 13,
                fontWeight: 600,
                marginBottom: 8,
              }}
            >
              {t("form.title")}
            </label>
            <input
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder={t("form.titlePlaceholder")}
              style={{ padding: "12px 14px" }}
            />
            {title.length > 0 && title.trim().length < 3 && (
              <div style={{ fontSize: 12, color: "#dc2626", marginTop: 6 }}>
                {t("form.min3")}
              </div>
            )}
          </div>

          {/* Price */}
          <div>
            <label
              className="muted"
              style={{
                display: "block",
                fontSize: 13,
                fontWeight: 600,
                marginBottom: 8,
              }}
            >
              {t("form.price")}
            </label>
            <div style={{ position: "relative" }}>
              <input
                type="number"
                value={price}
                onChange={(e) => setPrice(e.target.value)}
                placeholder="0"
                min="0"
                style={{ padding: "12px 14px", paddingRight: 40 }}
              />
              <span
                style={{
                  position: "absolute",
                  right: 14,
                  top: "50%",
                  transform: "translateY(-50%)",
                  color: "var(--muted)",
                  fontWeight: 600,
                  pointerEvents: "none",
                }}
              >
                &#8381;
              </span>
            </div>
          </div>

          {/* Description */}
          <div>
            <label
              className="muted"
              style={{
                display: "block",
                fontSize: 13,
                fontWeight: 600,
                marginBottom: 8,
              }}
            >
              {t("form.description")}
            </label>
            <textarea
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              rows={6}
              placeholder={t("form.descriptionPlaceholder")}
              style={{ padding: "12px 14px" }}
            />
            {description.length > 0 && description.trim().length < 10 && (
              <div style={{ fontSize: 12, color: "#dc2626", marginTop: 6 }}>
                {t("form.min10")}
              </div>
            )}
          </div>

          {/* Media upload */}
          <div>
            <label
              className="muted"
              style={{
                display: "block",
                fontSize: 13,
                fontWeight: 600,
                marginBottom: 8,
              }}
            >
              {t("form.media")}
            </label>
            <MediaUpload
              existingMedia={visibleExistingMedia}
              newFiles={newFiles}
              onAddFiles={handleAddFiles}
              onRemoveExisting={handleRemoveExisting}
              onRemoveNew={handleRemoveNew}
              onSetCoverExisting={handleSetCoverExisting}
              onSetCoverNew={handleSetCoverNew}
              onReorderExisting={(ids) => {
                setExistingMedia((prev) => {
                  const map = new Map(prev.map((m) => [m.id, m]));
                  const reordered = ids.map((id) => map.get(id)!).filter(Boolean);
                  const rest = prev.filter((m) => !ids.includes(m.id));
                  return [...reordered, ...rest];
                });
              }}
              onReorderNew={(indices) => {
                setNewFiles((prev) => {
                  const reordered = indices.map((i) => prev[i]);
                  if (newCoverIndex !== null) {
                    const newIdx = indices.indexOf(newCoverIndex);
                    setNewCoverIndex(newIdx === -1 ? null : newIdx);
                  }
                  return reordered;
                });
              }}
              newCoverIndex={newCoverIndex}
            />
            {!isRealEstate && (
              <div className="app-only-hint">
                {t("form.appOnly360")}
                {isTransport && <p className="app-only-howto">{t("form.interiorHowTo")}</p>}
              </div>
            )}
          </div>

          {isRealEstate && listingLoaded && (
            <>
              <hr style={{ margin: 0 }} />
              <div>
                <label style={{ display: "block", fontSize: 13, fontWeight: 600, marginBottom: 8 }}>
                  {t("tour.edit.title")}
                </label>
                <TourEditor listingId={Number(id)} />
              </div>
            </>
          )}

          <hr style={{ margin: 0 }} />

          {/* Submit */}
          <div style={{ display: "flex", gap: 10 }}>
            {isDraft && (
              <button
                className="btn primary"
                disabled={!canSave || submitting}
                onClick={() => handleSubmit(true)}
                style={{
                  padding: "14px 20px",
                  fontSize: 16,
                  flex: 1,
                  opacity: !canSave || submitting ? 0.6 : 1,
                }}
              >
                {submitting ? t("listing.publishing") : t("form.publish")}
              </button>
            )}
            <button
              className={isDraft ? "btn" : "btn primary"}
              disabled={!canSave || submitting}
              onClick={() => handleSubmit()}
              style={{
                padding: "14px 20px",
                fontSize: 16,
                flex: 1,
                opacity: !canSave || submitting ? 0.6 : 1,
              }}
            >
              {submitting ? t("common.saving") : isDraft ? t("form.saveDraft") : t("form.saveChanges")}
            </button>
            <button
              className="btn"
              onClick={() => router.push(isDraft ? "/me/drafts" : "/me/items")}
              style={{ padding: "14px 20px", fontSize: 16 }}
            >
              {t("common.cancel")}
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
