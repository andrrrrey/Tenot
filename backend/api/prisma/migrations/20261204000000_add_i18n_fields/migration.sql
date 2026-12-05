-- Мультиязычность RU/EN
ALTER TABLE "User" ADD COLUMN "locale" TEXT NOT NULL DEFAULT 'ru';
ALTER TABLE "Category" ADD COLUMN "nameEn" TEXT;
ALTER TABLE "CategoryField" ADD COLUMN "labelEn" TEXT;
ALTER TABLE "CategoryField" ADD COLUMN "optionsEn" JSONB;
