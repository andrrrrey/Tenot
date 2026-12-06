-- п. 2.14: черный/белый список пользователей и статус «Проверенный продавец»
ALTER TABLE "User" ADD COLUMN "lastIp" TEXT;
ALTER TABLE "User" ADD COLUMN "isBlocked" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "User" ADD COLUMN "blockReason" TEXT;
ALTER TABLE "User" ADD COLUMN "blockedAt" TIMESTAMP(3);
ALTER TABLE "User" ADD COLUMN "blockedPhone" TEXT;
ALTER TABLE "User" ADD COLUMN "blockedIpMask" TEXT;
ALTER TABLE "User" ADD COLUMN "isPartner" BOOLEAN NOT NULL DEFAULT false;
ALTER TABLE "User" ADD COLUMN "isVerifiedSeller" BOOLEAN NOT NULL DEFAULT false;
CREATE INDEX "User_blockedPhone_idx" ON "User"("blockedPhone");

ALTER TABLE "Listing" ADD COLUMN "hiddenByBlock" BOOLEAN NOT NULL DEFAULT false;

-- п. 2.15: водяной знак на медиа объявлений
ALTER TABLE "ListingImage" ADD COLUMN "watermark" TEXT NOT NULL DEFAULT 'none';
