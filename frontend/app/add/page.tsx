"use client";

import { useEffect, useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { useRequireRole } from "@/hooks/useRequireRole";
import { createListing, uploadListingMedia, getAveragePrice, type ListingAttributeValue } from "@/services/listings";
import { getCategories, type Category } from "@/services/categories";
import { getCarMakes, getCarModels, type CarMake, type CarModel } from "@/services/car-makes";
import { CitySearchPopup } from "@/components/CitySearchPopup";
import { MediaUpload, type NewMediaFile } from "@/components/MediaUpload";
import { IconPlus, IconCheck } from "@/components/Icons";
import { CategorySelect } from "@/components/CategorySelect";
import { DynamicAttributeFields } from "@/components/DynamicCategoryFields";
import { categoryHasAutoProfile, categoryHasRealEstateProfile, categoryIsTransport } from "@/lib/categoryTree";
import { useT } from "@/i18n/I18nProvider";
import { formatPrice } from "@/lib/format";

export default function AddPage() {
  const router = useRouter();
  const { user, loading: authLoading } = useRequireRole(["USER", "ADMIN"]);
  const { t, locale } = useT();

  const [categories, setCategories] = useState<Category[]>([]);
  const [categoryId, setCategoryId] = useState<string>("");
  const [cityId, setCityId] = useState<string>("");
  const [cityName, setCityName] = useState<string>("");
  const [allCities, setAllCities] = useState(false);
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

  const [newFiles, setNewFiles] = useState<NewMediaFile[]>([]);
  const [newCoverIndex, setNewCoverIndex] = useState<number | null>(null);
  const [avgPrice, setAvgPrice] = useState<number | null>(null);

  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    getCategories()
      .then((cats) => {
        setCategories(cats);
        if (cats.length > 0) {
          setCategoryId(String(cats[0].id));
        }
      })
      .catch(() => setCategories([]));
    getCarMakes().then(setCarMakes).catch(() => setCarMakes([]));
  }, []);

  // Load models when make changes
  useEffect(() => {
    if (carMakeId) {
      getCarModels(Number(carMakeId))
        .then(setCarModels)
        .catch(() => setCarModels([]));
    } else {
      setCarModels([]);
    }
    setCarModelId("");
  }, [carMakeId]);

  // Check if selected category has car filter
  const selectedCategoryHasCarFilter = useMemo(() => {
    return !!categoryId && categoryHasAutoProfile(categories, Number(categoryId));
  }, [categoryId, categories]);
  const isRealEstate = !!categoryId && categoryHasRealEstateProfile(categories, Number(categoryId));
  const isTransport = !!categoryId && categoryIsTransport(categories, Number(categoryId));

  // Reset car fields when switching to non-car category
  useEffect(() => {
    if (!selectedCategoryHasCarFilter) {
      setCarMakeId("");
      setCarModelId("");
      setCarYear("");
    }
  }, [selectedCategoryHasCarFilter]);

  // Fetch average price when category changes
  useEffect(() => {
    if (!categoryId) { setAvgPrice(null); return; }
    getAveragePrice(Number(categoryId))
      .then((r) => setAvgPrice(r.avg))
      .catch(() => setAvgPrice(null));
  }, [categoryId]);

  const canPublish = useMemo(() => {
    return (
      title.trim().length >= 3 &&
      Number(price) > 0 &&
      description.trim().length >= 10 &&
      categoryId
    );
  }, [title, price, description, categoryId]);

  const canSaveDraft = useMemo(() => {
    return title.trim().length > 0 || description.trim().length > 0 || Number(price) > 0;
  }, [title, description, price]);

  const handleAddFiles = (files: NewMediaFile[]) => {
    setNewFiles((prev) => {
      const updated = [...prev, ...files];
      if (newCoverIndex === null) {
        const firstImgIdx = updated.findIndex((f) => f.type === "image");
        if (firstImgIdx !== -1) setNewCoverIndex(firstImgIdx);
      }
      return updated;
    });
  };

  const handleRemoveNew = (index: number) => {
    setNewFiles((prev) => {
      const updated = prev.filter((_, i) => i !== index);
      if (newCoverIndex === index) {
        const firstImgIdx = updated.findIndex((f) => f.type === "image");
        setNewCoverIndex(firstImgIdx === -1 ? null : firstImgIdx);
      } else if (newCoverIndex !== null && newCoverIndex > index) {
        setNewCoverIndex(newCoverIndex - 1);
      }
      return updated;
    });
  };

  const handleSetCoverNew = (index: number) => {
    setNewCoverIndex(index);
  };

  const handleSubmit = async (status: 'PUBLISHED' | 'DRAFT' = 'PUBLISHED') => {
    if (status === 'PUBLISHED' && !canPublish) return;
    if (status === 'DRAFT' && !canSaveDraft) return;
    setSubmitting(true);
    setError(null);

    try {
      const listing = await createListing({
        title: title.trim() || "Черновик",
        description: description.trim() || " ",
        price: Number(price) || 0,
        categoryId: Number(categoryId) || 1,
        ...(allCities ? { allCities: true } : cityId ? { cityId: Number(cityId) } : {}),
        ...(selectedCategoryHasCarFilter && carMakeId ? { carMakeId: Number(carMakeId) } : {}),
        ...(selectedCategoryHasCarFilter && carModelId ? { carModelId: Number(carModelId) } : {}),
        ...(selectedCategoryHasCarFilter && carYear ? { carYear: Number(carYear) } : {}),
        attributes,
        status,
      });

      if (newFiles.length > 0) {
        await uploadListingMedia(
          listing.id,
          newFiles.map((f) => f.file),
          newCoverIndex !== null ? newCoverIndex : undefined,
        );
      }

      router.push(status === 'DRAFT' ? "/me/drafts" : "/me/items");
    } catch (e: any) {
      setError(e.message || t("form.createError"));
    } finally {
      setSubmitting(false);
    }
  };

  if (authLoading) {
    return (
      <div>
        <div className="card" style={{ textAlign: "center", padding: 48 }}>
          <div className="muted">{t("common.loading")}</div>
        </div>
      </div>
    );
  }

  if (!user) return null;

  const isAdmin = user.role === "ADMIN";

  return (
    <div>
      {/* Header */}
      <div style={{ marginBottom: 24 }}>
        <div style={{ display: "flex", alignItems: "center", gap: 12, marginBottom: 6 }}>
          <div
            style={{
              width: 42,
              height: 42,
              borderRadius: 14,
              background: "var(--brand)",
              display: "flex",
              alignItems: "center",
              justifyContent: "center",
              flexShrink: 0,
              boxShadow: "0 4px 16px var(--brand-glow)",
            }}
          >
            <IconPlus size={20} color="#fff" strokeWidth={2.4} />
          </div>
          <div>
            <h1 className="h2" style={{ margin: 0 }}>{t("form.newListing")}</h1>
            <p className="muted" style={{ margin: 0, fontSize: 13, marginTop: 2 }}>
              {t("form.fillInfo")}
            </p>
          </div>
        </div>
      </div>

      {error && (
        <div className="alert error" style={{ marginBottom: 20 }}>
          {error}
        </div>
      )}

      {/* Form */}
      <div className="card" style={{ padding: "28px 28px" }}>
        <div style={{ display: "flex", flexDirection: "column", gap: 22 }}>

          {/* Category */}
          <div>
            <div className="field-label">{t("form.category")}</div>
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
                <select value={carMakeId} onChange={(e) => setCarMakeId(e.target.value)}>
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
                  className="input"
                  type="number"
                  placeholder={t("form.yearPlaceholder")}
                  min={1900}
                  max={new Date().getFullYear()}
                  value={carYear}
                  onChange={(e) => setCarYear(e.target.value)}
                />
              </div>
            </div>
          )}

          {/* City */}
          <div>
            <div className="field-label">{t("form.city")}</div>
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
            <div className="field-label">{t("form.title")}</div>
            <input
              className="input"
              value={title}
              onChange={(e) => setTitle(e.target.value)}
              placeholder={t("form.titlePlaceholder")}
            />
            {title.length > 0 && title.trim().length < 3 && (
              <div style={{ fontSize: 12, color: "#dc2626", marginTop: 6 }}>
                {t("form.min3")}
              </div>
            )}
          </div>

          {/* Price */}
          <div>
            <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 7 }}>
              <div className="field-label" style={{ margin: 0 }}>{t("form.price")}</div>
              {avgPrice !== null && avgPrice > 0 && (
                <div style={{ fontSize: 12, color: "var(--muted)", fontWeight: 500 }}>
                  {t("form.avgPrice")}{" "}
                  <button
                    type="button"
                    onClick={() => setPrice(String(Math.round(avgPrice)))}
                    style={{ background: "none", border: "none", cursor: "pointer", color: "var(--brand)", fontWeight: 700, fontSize: 12, padding: 0 }}
                  >
                    {formatPrice(avgPrice, locale)}
                  </button>
                </div>
              )}
            </div>
            <div style={{ position: "relative" }}>
              <input
                type="number"
                className="input"
                value={price}
                onChange={(e) => setPrice(e.target.value)}
                placeholder="0"
                min="0"
                style={{ paddingRight: 48 }}
              />
              <span
                style={{
                  position: "absolute",
                  right: 16,
                  top: "50%",
                  transform: "translateY(-50%)",
                  color: "var(--muted)",
                  fontWeight: 700,
                  fontSize: 16,
                  pointerEvents: "none",
                }}
              >
                ₽
              </span>
            </div>
          </div>

          {/* Description */}
          <div>
            <div className="field-label">{t("form.description")}</div>
            <textarea
              className="input"
              value={description}
              onChange={(e) => setDescription(e.target.value)}
              rows={6}
              placeholder={t("form.descriptionPlaceholder")}
            />
            {description.length > 0 && description.trim().length < 10 && (
              <div style={{ fontSize: 12, color: "#dc2626", marginTop: 6 }}>
                {t("form.min10")}
              </div>
            )}
          </div>

          {/* Media */}
          <div>
            <div className="field-label">{t("form.media")}</div>
            <MediaUpload
              existingMedia={[]}
              newFiles={newFiles}
              onAddFiles={handleAddFiles}
              onRemoveExisting={() => {}}
              onRemoveNew={handleRemoveNew}
              onSetCoverExisting={() => {}}
              onSetCoverNew={handleSetCoverNew}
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
            <div className="app-only-hint">
              {isRealEstate ? t("tour.edit.afterPublish") : t("form.appOnly360")}
              {isTransport && <p className="app-only-howto">{t("form.interiorHowTo")}</p>}
            </div>
          </div>

          <hr style={{ margin: 0 }} />

          <div style={{ display: "flex", gap: 10, flexWrap: "wrap" }}>
            <button
              className="btn primary"
              disabled={!canPublish || submitting}
              onClick={() => handleSubmit('PUBLISHED')}
              style={{ flex: 1, padding: "14px 24px", fontSize: 15, opacity: !canPublish || submitting ? 0.6 : 1, gap: 8 }}
            >
              {submitting ? (
                t("listing.publishing")
              ) : (
                <>
                  <IconCheck size={17} strokeWidth={2.2} />
                  {t("form.publish")}
                </>
              )}
            </button>
            <button
              className="btn"
              disabled={!canSaveDraft || submitting}
              onClick={() => handleSubmit('DRAFT')}
              style={{ padding: "14px 20px", fontSize: 15, opacity: !canSaveDraft || submitting ? 0.6 : 1 }}
            >
              {t("form.saveDraft")}
            </button>
          </div>
        </div>
      </div>

      {/* Tips */}
      <div
        className="card"
        style={{
          marginTop: 16,
          padding: "18px 24px",
          background: "rgba(37,99,235,0.04)",
          border: "1px solid rgba(37,99,235,0.1)",
        }}
      >
        <div style={{ fontWeight: 600, fontSize: 14, marginBottom: 10, color: "var(--brand)" }}>
          {t("form.tipsTitle")}
        </div>
        <ul
          style={{
            margin: 0,
            paddingLeft: 18,
            fontSize: 13,
            color: "var(--muted)",
            display: "flex",
            flexDirection: "column",
            gap: 6,
            lineHeight: 1.5,
          }}
        >
          <li>{t("form.tip1")}</li>
          <li>{t("form.tip2")}</li>
          <li>{t("form.tip3")}</li>
          <li>{t("form.tip4")}</li>
        </ul>
      </div>
    </div>
  );
}
