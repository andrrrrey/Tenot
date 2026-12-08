"use client";

import { useEffect, useMemo, useRef, useState, useCallback } from "react";
import { useSearchParams } from "next/navigation";
import { getListings, type Listing, type AttributeFilter, type ListingSort, type Kind360 } from "@/services/listings";
import { getCategories, type Category } from "@/services/categories";
import { getFavorites } from "@/services/favorites";
import { getCarMakes, getCarModels, type CarMake, type CarModel } from "@/services/car-makes";
import { ListingCard } from "@/components/ListingCard";
import { CitySearchPopup } from "@/components/CitySearchPopup";
import { SearchInput, saveSearchTerm } from "@/components/SearchInput";
import { getFuzzyCorrection } from "@/services/listings";
import { useMe } from "@/hooks/useMe";
import { CategorySelect } from "@/components/CategorySelect";
import { DynamicCatalogFilters } from "@/components/DynamicCategoryFields";
import { categoryHasAutoProfile } from "@/lib/categoryTree";
import { useT } from "@/i18n/I18nProvider";
import { categoryName } from "@/lib/format";

function TypoSuggestion({ query, onSelect }: { query: string; onSelect: (v: string) => void }) {
  const [correction, setCorrection] = useState<string | null>(null);
  const [checked, setChecked] = useState("");
  const { t } = useT();

  useEffect(() => {
    if (!query.trim() || query === checked) return;
    setChecked(query);
    setCorrection(null);
    getFuzzyCorrection(query.trim())
      .then((r) => setCorrection(r.correction))
      .catch(() => {});
  }, [query, checked]);

  if (!correction) return null;
  return (
    <div style={{ marginTop: 14, fontSize: 13 }}>
      {t("search.didYouMean")}{" "}
      <button
        className="btn ghost"
        onClick={() => onSelect(correction)}
        style={{ fontSize: 13, padding: "2px 8px", color: "var(--brand)", fontWeight: 600 }}
      >
        {correction}
      </button>
    </div>
  );
}

export default function SearchClient() {
  const searchParams = useSearchParams();
  const { user } = useMe();
  const { t, tp, locale } = useT();
  const [listings, setListings] = useState<Listing[]>([]);
  const [categories, setCategories] = useState<Category[]>([]);
  const [favoriteIds, setFavoriteIds] = useState<Set<number>>(new Set());
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [q, setQ] = useState(searchParams.get("q") || "");
  const [categoryId, setCategoryId] = useState<string>(searchParams.get("category") || "");
  const [cityId, setCityId] = useState<string>(searchParams.get("cityId") || "");
  const [cityName, setCityName] = useState("");
  const [minPrice, setMinPrice] = useState(searchParams.get("minPrice") || "");
  const [maxPrice, setMaxPrice] = useState(searchParams.get("maxPrice") || "");
  const [sort, setSort] = useState<ListingSort>("relevance");
  const [only360, setOnly360] = useState(searchParams.get("has360") === "true");
  // Раздел «Объявления 360°»: все объявления с 360°-контентом, только базовые фильтры
  const [is360Section, setIs360Section] = useState(searchParams.get("section") === "360");
  const [kind360, setKind360] = useState<"" | Kind360>("");
  const [filtersOpen, setFiltersOpen] = useState(false);
  const [attributeFilters, setAttributeFilters] = useState<Record<string, AttributeFilter>>({});

  // Car filter state
  const [carMakes, setCarMakes] = useState<CarMake[]>([]);
  const [carModels, setCarModels] = useState<CarModel[]>([]);
  const [carMakeId, setCarMakeId] = useState<string>("");
  const [carModelId, setCarModelId] = useState<string>("");
  const [carYearFrom, setCarYearFrom] = useState<string>("");
  const [carYearTo, setCarYearTo] = useState<string>("");

  // Sync URL params when they change (e.g. user searches from header while on /search)
  const prevSearchParamsRef = useRef(searchParams.toString());
  useEffect(() => {
    const current = searchParams.toString();
    if (current === prevSearchParamsRef.current) return;
    prevSearchParamsRef.current = current;
    setQ(searchParams.get("q") || "");
    const newCat = searchParams.get("category") || "";
    setCategoryId(newCat);
    setAttributeFilters({});
    setCityId(searchParams.get("cityId") || "");
    setCityName("");
    setMinPrice(searchParams.get("minPrice") || "");
    setMaxPrice(searchParams.get("maxPrice") || "");
    setIs360Section(searchParams.get("section") === "360");
    setKind360("");
  }, [searchParams]);

  useEffect(() => {
    getCategories().then(setCategories).catch(() => setCategories([]));
    getCarMakes().then(setCarMakes).catch(() => setCarMakes([]));
  }, []);

  useEffect(() => {
    if (user) {
      getFavorites()
        .then((favs) => setFavoriteIds(new Set(favs.map((f) => f.listingId))))
        .catch(() => {});
    }
  }, [user]);

  // Load models when make is selected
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

  // Determine if selected category has car filter enabled
  const selectedCategoryHasCarFilter = useMemo(() => {
    return !is360Section && !!categoryId && categoryHasAutoProfile(categories, Number(categoryId));
  }, [categoryId, categories, is360Section]);

  // Reset car filters when switching to non-car category
  useEffect(() => {
    if (!selectedCategoryHasCarFilter) {
      setCarMakeId("");
      setCarModelId("");
      setCarYearFrom("");
      setCarYearTo("");
    }
  }, [selectedCategoryHasCarFilter]);

  useEffect(() => {
    const timer = setTimeout(() => {
      setLoading(true);
      setError(null);

      const params: {
        categoryId?: number;
        minPrice?: number;
        maxPrice?: number;
        search?: string;
        cityId?: number;
        carMakeId?: number;
        carModelId?: number;
        carYearFrom?: number;
        carYearTo?: number;
        attributeFilters?: Record<string, AttributeFilter>;
        has360?: boolean;
        kind360?: Kind360;
        sort?: ListingSort;
      } = { sort };

      if (categoryId) params.categoryId = Number(categoryId);
      if (cityId) params.cityId = Number(cityId);
      if (minPrice && !isNaN(Number(minPrice))) params.minPrice = Number(minPrice);
      if (maxPrice && !isNaN(Number(maxPrice))) params.maxPrice = Number(maxPrice);
      if (q.trim()) params.search = q.trim();
      if (only360 || is360Section) params.has360 = true;
      if (is360Section && kind360) params.kind360 = kind360;

      if (selectedCategoryHasCarFilter) {
        if (carMakeId) params.carMakeId = Number(carMakeId);
        if (carModelId) params.carModelId = Number(carModelId);
        if (carYearFrom && !isNaN(Number(carYearFrom))) params.carYearFrom = Number(carYearFrom);
        if (carYearTo && !isNaN(Number(carYearTo))) params.carYearTo = Number(carYearTo);
      }
      const activeAttributeFilters = Object.fromEntries(
        Object.entries(attributeFilters).filter(([, filter]) =>
          filter.value !== undefined || filter.min !== undefined || filter.max !== undefined),
      );
      if (!is360Section && Object.keys(activeAttributeFilters).length) params.attributeFilters = activeAttributeFilters;

      if (q.trim()) saveSearchTerm(q.trim());

      getListings(params)
        .then(setListings)
        .catch((e) => {
          setError(e.message || t("search.loadError"));
          setListings([]);
        })
        .finally(() => setLoading(false));
    }, 300);

    return () => clearTimeout(timer);
  }, [q, categoryId, cityId, minPrice, maxPrice, carMakeId, carModelId, carYearFrom, carYearTo, selectedCategoryHasCarFilter, attributeFilters, only360, is360Section, kind360, sort]);

  // Порядок задаёт сервер (ранжирование с приоритетом 360°-контента, п. 2.13)
  const sortedListings = listings;

  const reset360Filters = () => {
    setQ(""); setCityId(""); setCityName(""); setCategoryId(""); setKind360("");
    setMinPrice(""); setMaxPrice(""); setSort("relevance");
  };

  const handleFavoriteChange = (listingId: number, isFav: boolean) => {
    setFavoriteIds((prev) => {
      const next = new Set(prev);
      if (isFav) next.add(listingId);
      else next.delete(listingId);
      return next;
    });
  };

  return (
    <>
    <style>{`
      @media (max-width: 768px) {
        .search-filters-toggle { display: flex !important; }
        .search-filters-body { display: none !important; flex-direction: column; gap: 14px; }
        .search-filters-body.open { display: flex !important; }
        .search-results-grid { grid-template-columns: repeat(2, minmax(0, 1fr)) !important; }
      }
      @media (max-width: 900px) {
        .search-layout > aside,
        .search-layout > section {
          width: 100% !important;
          min-width: 0 !important;
          max-width: 100% !important;
          box-sizing: border-box !important;
        }
      }
    `}</style>
    <div className="grid search-layout" style={{ alignItems: "start" }}>
      {/* Sidebar */}
      <aside
        className="card"
        style={{
          gridColumn: "span 3",
          position: "sticky",
          top: 76,
          alignSelf: "start",
          padding: 20,
        }}
      >
        <div style={{ display: "flex", alignItems: "center", justifyContent: "space-between", marginBottom: 16 }}>
          <div className="h2">{t("search.filters")}</div>
          <button
            className="btn search-filters-toggle"
            onClick={() => setFiltersOpen(v => !v)}
            style={{ display: "none", fontSize: 13, padding: "6px 12px" }}
          >
            {filtersOpen ? t("search.hide") : t("search.show")}
          </button>
        </div>

        <div className={`search-filters-body${filtersOpen ? " open" : ""}`} style={{ flexDirection: "column", gap: 14 }}>
          <div>
            <div className="field-label">{t("search.query")}</div>
            <SearchInput
              value={q}
              onChange={setQ}
              onSubmit={(v) => saveSearchTerm(v)}
              placeholder={t("search.queryPlaceholder")}
            />
          </div>

          <div>
            <div className="field-label">{t("search.city")}</div>
            <CitySearchPopup
              value={cityId}
              selectedName={cityName}
              onChange={(id, name) => { setCityId(id); setCityName(name); }}
              placeholder={t("common.allCities")}
            />
          </div>

          {is360Section ? (
            <>
              <div>
                <div className="field-label">{t("cat360.section")}</div>
                <select value={categoryId} onChange={(e) => setCategoryId(e.target.value)}>
                  <option value="">{t("cat360.allSections")}</option>
                  {categories.map((c) => (
                    <option key={c.id} value={c.id}>{categoryName(c, locale)}</option>
                  ))}
                </select>
              </div>
              <div>
                <div className="field-label">{t("cat360.kind")}</div>
                <select value={kind360} onChange={(e) => setKind360(e.target.value as "" | Kind360)}>
                  <option value="">{t("cat360.kind.all")}</option>
                  <option value="spin">{t("cat360.kind.spin")}</option>
                  <option value="interior">{t("cat360.kind.interior")}</option>
                  <option value="tour">{t("cat360.kind.tour")}</option>
                </select>
              </div>
            </>
          ) : (
            <>
              <div>
                <div className="field-label">{t("search.category")}</div>
                <CategorySelect categories={categories} value={categoryId} emptyLabel={t("search.allCategories")}
                  onChange={(value) => { setCategoryId(value); setAttributeFilters({}); }} />
              </div>

              <DynamicCatalogFilters categoryId={categoryId} values={attributeFilters} onChange={setAttributeFilters} />
            </>
          )}

          {/* Car filters — shown only when selected category has hasCarFilter=true */}
          {selectedCategoryHasCarFilter && (
            <>
              <div
                style={{
                  borderTop: "1px solid var(--line-solid)",
                  paddingTop: 14,
                  display: "flex",
                  flexDirection: "column",
                  gap: 14,
                }}
              >
                <div style={{ fontSize: 12, fontWeight: 700, color: "var(--brand)", textTransform: "uppercase", letterSpacing: "0.05em" }}>
                  {t("search.carParams")}
                </div>

                <div>
                  <div className="field-label">{t("search.make")}</div>
                  <select
                    value={carMakeId}
                    onChange={(e) => setCarMakeId(e.target.value)}
                  >
                    <option value="">{t("search.allMakes")}</option>
                    {carMakes.map((m) => (
                      <option key={m.id} value={m.id}>{m.name}</option>
                    ))}
                  </select>
                </div>

                <div>
                  <div className="field-label">{t("search.model")}</div>
                  <select
                    value={carModelId}
                    onChange={(e) => setCarModelId(e.target.value)}
                    disabled={!carMakeId}
                  >
                    <option value="">{t("search.allModels")}</option>
                    {carModels.map((m) => (
                      <option key={m.id} value={m.id}>
                        {m.name}{m.generation ? ` (${m.generation})` : ""}
                      </option>
                    ))}
                  </select>
                </div>

                <div>
                  <div className="field-label">{t("search.year")}</div>
                  <div style={{ display: "flex", gap: 8 }}>
                    <input
                      className="input"
                      placeholder={t("common.from")}
                      type="number"
                      min={1900}
                      max={new Date().getFullYear()}
                      value={carYearFrom}
                      onChange={(e) => setCarYearFrom(e.target.value)}
                    />
                    <input
                      className="input"
                      placeholder={t("common.to")}
                      type="number"
                      min={1900}
                      max={new Date().getFullYear()}
                      value={carYearTo}
                      onChange={(e) => setCarYearTo(e.target.value)}
                    />
                  </div>
                </div>
              </div>
            </>
          )}

          <div>
            <div className="field-label">{t("search.price")}</div>
            <div style={{ display: "flex", gap: 8 }}>
              <input
                className="input"
                placeholder={t("common.from")}
                type="number"
                value={minPrice}
                onChange={(e) => setMinPrice(e.target.value)}
              />
              <input
                className="input"
                placeholder={t("common.to")}
                type="number"
                value={maxPrice}
                onChange={(e) => setMaxPrice(e.target.value)}
              />
            </div>
          </div>

          <div>
            <div className="field-label">{t("search.sort")}</div>
            <select value={sort} onChange={(e) => setSort(e.target.value as ListingSort)}>
              <option value="relevance">{t("search.sort.relevance")}</option>
              <option value="cheap">{t("search.sort.cheap")}</option>
              <option value="expensive">{t("search.sort.expensive")}</option>
              <option value="new">{t("search.sort.new")}</option>
            </select>
          </div>

          {is360Section ? (
            <button className="btn" onClick={reset360Filters}>{t("cat360.reset")}</button>
          ) : (
            <label style={{ display: "flex", alignItems: "center", gap: 8, cursor: "pointer" }}>
              <input
                type="checkbox"
                checked={only360}
                onChange={(e) => setOnly360(e.target.checked)}
                style={{ width: "auto" }}
              />
              <span>{t("search.only360")}</span>
            </label>
          )}
        </div>
      </aside>

      {/* Results */}
      <section style={{ gridColumn: "span 9" }}>
        <div
          style={{
            display: "flex",
            alignItems: "center",
            justifyContent: "space-between",
            flexWrap: "wrap",
            gap: 8,
            marginBottom: 16,
          }}
        >
          {is360Section ? (
            <div>
              <h1 className="h2" style={{ margin: 0 }}>{t("cat360.title")}</h1>
              <div className="muted" style={{ fontSize: 13, marginTop: 4 }}>{t("cat360.subtitle")}</div>
            </div>
          ) : (
            <div className="h2">{t("search.results")}</div>
          )}
          <div
            style={{
              fontSize: 13,
              color: "var(--muted)",
              fontWeight: 500,
              background: "var(--card-solid)",
              padding: "6px 14px",
              borderRadius: 999,
              border: "1px solid var(--line-solid)",
              boxShadow: "var(--shadow-xs)",
            }}
          >
            {loading ? t("common.loading") : tp("search.count", sortedListings.length)}
          </div>
        </div>

        {error && (
          <div className="alert error" style={{ marginBottom: 16 }}>
            {error}
          </div>
        )}

        {loading ? (
          <div
            className="search-results-grid"
            style={{
              display: "grid",
              gridTemplateColumns: "repeat(3, minmax(0, 1fr))",
              gap: 16,
            }}
          >
            {Array.from({ length: 6 }).map((_, i) => (
              <div key={i} className="skeleton" style={{ height: 280, borderRadius: "var(--radius-lg)" }} />
            ))}
          </div>
        ) : (
          <div
            className="search-results-grid"
            style={{
              display: "grid",
              gridTemplateColumns: "repeat(3, minmax(0, 1fr))",
              gap: 16,
            }}
          >
            {sortedListings.map((listing) => (
              <ListingCard
                key={listing.id}
                listing={listing}
                isFavorite={favoriteIds.has(listing.id)}
                onFavoriteChange={handleFavoriteChange}
              />
            ))}

            {!loading && sortedListings.length === 0 && (
              <div
                className="card"
                style={{
                  gridColumn: "1 / -1",
                  textAlign: "center",
                  padding: 48,
                  color: "var(--muted)",
                }}
              >
                <div style={{ fontSize: 48, marginBottom: 12, opacity: 0.3 }}>
                  <svg width="48" height="48" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.2">
                    <circle cx="11" cy="11" r="7" />
                    <path d="M20 20l-3.5-3.5" />
                  </svg>
                </div>
                <div style={{ fontWeight: 600, fontSize: 16, marginBottom: 6 }}>{t("common.nothingFound")}</div>
                <div style={{ fontSize: 14 }}>{t("search.tryChange")}</div>
                <TypoSuggestion query={q} onSelect={setQ} />
              </div>
            )}
          </div>
        )}
      </section>
    </div>
    </>
  );
}
