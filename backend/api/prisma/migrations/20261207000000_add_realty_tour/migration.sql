-- 360°-тур для недвижимости: планы и комнаты-панорамы
ALTER TABLE "Listing" ADD COLUMN "hasTour" BOOLEAN NOT NULL DEFAULT false;

CREATE TABLE "ListingPlan" (
    "id" SERIAL NOT NULL,
    "listingId" INTEGER NOT NULL,
    "url" TEXT NOT NULL,
    "width" INTEGER NOT NULL,
    "height" INTEGER NOT NULL,
    "title" TEXT,
    "order" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "ListingPlan_pkey" PRIMARY KEY ("id")
);

CREATE TABLE "ListingRoom" (
    "id" SERIAL NOT NULL,
    "listingId" INTEGER NOT NULL,
    "planId" INTEGER,
    "name" TEXT NOT NULL,
    "x" DOUBLE PRECISION,
    "y" DOUBLE PRECISION,
    "panoramaUrl" TEXT,
    "previewUrl" TEXT,
    "width" INTEGER,
    "height" INTEGER,
    "source" TEXT NOT NULL DEFAULT 'upload',
    "status" TEXT NOT NULL DEFAULT 'empty',
    "error" TEXT,
    "order" INTEGER NOT NULL DEFAULT 0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "ListingRoom_pkey" PRIMARY KEY ("id")
);

CREATE INDEX "ListingPlan_listingId_idx" ON "ListingPlan"("listingId");
CREATE INDEX "ListingRoom_listingId_idx" ON "ListingRoom"("listingId");

ALTER TABLE "ListingPlan" ADD CONSTRAINT "ListingPlan_listingId_fkey" FOREIGN KEY ("listingId") REFERENCES "Listing"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ListingRoom" ADD CONSTRAINT "ListingRoom_listingId_fkey" FOREIGN KEY ("listingId") REFERENCES "Listing"("id") ON DELETE CASCADE ON UPDATE CASCADE;
ALTER TABLE "ListingRoom" ADD CONSTRAINT "ListingRoom_planId_fkey" FOREIGN KEY ("planId") REFERENCES "ListingPlan"("id") ON DELETE SET NULL ON UPDATE CASCADE;
