-- Wipes every account and task: the new required columns have no sensible
-- values for old rows, and this is still a prototype. The admin is created
-- again from ADMIN_PHONE/ADMIN_PASSWORD at the next start.
TRUNCATE "User" CASCADE;

-- AlterTable
ALTER TABLE "Task" ADD COLUMN     "businessId" TEXT,
ADD COLUMN     "distanceKm" DOUBLE PRECISION,
ADD COLUMN     "pickupLat" DOUBLE PRECISION,
ADD COLUMN     "pickupLng" DOUBLE PRECISION;

-- AlterTable
ALTER TABLE "TaskEvent" DROP COLUMN "update";

-- AlterTable
ALTER TABLE "TaskerApplication" DROP COLUMN "areas",
ADD COLUMN     "followInBackground" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "followMe" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "homeLat" DOUBLE PRECISION,
ADD COLUMN     "homeLng" DOUBLE PRECISION,
ADD COLUMN     "idBackId" TEXT NOT NULL,
ADD COLUMN     "idFrontId" TEXT NOT NULL,
ADD COLUMN     "radiusKm" INTEGER NOT NULL,
ADD COLUMN     "selfieId" TEXT NOT NULL;

-- AlterTable
ALTER TABLE "User" ADD COLUMN     "lastLat" DOUBLE PRECISION,
ADD COLUMN     "lastLng" DOUBLE PRECISION,
ADD COLUMN     "lastLocatedAt" TIMESTAMP(3);

-- CreateTable
CREATE TABLE "DeviceToken" (
    "token" TEXT NOT NULL,
    "sessionHash" TEXT NOT NULL,
    "language" TEXT NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DeviceToken_pkey" PRIMARY KEY ("token")
);

-- CreateTable
CREATE TABLE "Image" (
    "id" TEXT NOT NULL,
    "ownerId" TEXT NOT NULL,
    "mime" TEXT NOT NULL,
    "data" BYTEA NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Image_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Business" (
    "id" TEXT NOT NULL,
    "categories" TEXT[],
    "name" TEXT NOT NULL,
    "nameAr" TEXT NOT NULL,
    "branch" TEXT NOT NULL,
    "branchAr" TEXT NOT NULL,
    "lat" DOUBLE PRECISION NOT NULL,
    "lng" DOUBLE PRECISION NOT NULL,

    CONSTRAINT "Business_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Message" (
    "id" SERIAL NOT NULL,
    "taskId" TEXT NOT NULL,
    "senderId" TEXT NOT NULL,
    "text" TEXT,
    "imageId" TEXT,
    "at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Message_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "Rating" (
    "taskId" TEXT NOT NULL,
    "raterId" TEXT NOT NULL,
    "rateeId" TEXT NOT NULL,
    "ofTasker" BOOLEAN NOT NULL,
    "stars" INTEGER NOT NULL,
    "at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "Rating_pkey" PRIMARY KEY ("taskId","raterId")
);

-- CreateIndex
CREATE INDEX "DeviceToken_sessionHash_idx" ON "DeviceToken"("sessionHash");

-- CreateIndex
CREATE UNIQUE INDEX "Message_imageId_key" ON "Message"("imageId");

-- CreateIndex
CREATE INDEX "Message_taskId_idx" ON "Message"("taskId");

-- CreateIndex
CREATE INDEX "Rating_rateeId_idx" ON "Rating"("rateeId");

-- CreateIndex
CREATE UNIQUE INDEX "TaskerApplication_idFrontId_key" ON "TaskerApplication"("idFrontId");

-- CreateIndex
CREATE UNIQUE INDEX "TaskerApplication_idBackId_key" ON "TaskerApplication"("idBackId");

-- CreateIndex
CREATE UNIQUE INDEX "TaskerApplication_selfieId_key" ON "TaskerApplication"("selfieId");

-- AddForeignKey
ALTER TABLE "DeviceToken" ADD CONSTRAINT "DeviceToken_sessionHash_fkey" FOREIGN KEY ("sessionHash") REFERENCES "Session"("tokenHash") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "TaskerApplication" ADD CONSTRAINT "TaskerApplication_idFrontId_fkey" FOREIGN KEY ("idFrontId") REFERENCES "Image"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "TaskerApplication" ADD CONSTRAINT "TaskerApplication_idBackId_fkey" FOREIGN KEY ("idBackId") REFERENCES "Image"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "TaskerApplication" ADD CONSTRAINT "TaskerApplication_selfieId_fkey" FOREIGN KEY ("selfieId") REFERENCES "Image"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Image" ADD CONSTRAINT "Image_ownerId_fkey" FOREIGN KEY ("ownerId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Task" ADD CONSTRAINT "Task_businessId_fkey" FOREIGN KEY ("businessId") REFERENCES "Business"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Message" ADD CONSTRAINT "Message_taskId_fkey" FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Message" ADD CONSTRAINT "Message_senderId_fkey" FOREIGN KEY ("senderId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Message" ADD CONSTRAINT "Message_imageId_fkey" FOREIGN KEY ("imageId") REFERENCES "Image"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Rating" ADD CONSTRAINT "Rating_taskId_fkey" FOREIGN KEY ("taskId") REFERENCES "Task"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Rating" ADD CONSTRAINT "Rating_raterId_fkey" FOREIGN KEY ("raterId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "Rating" ADD CONSTRAINT "Rating_rateeId_fkey" FOREIGN KEY ("rateeId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;


-- Partner shops. shortcut: pins are approximate (mall or street level) and the
-- list is unverified sample data; check each branch on Google Maps before a demo.
INSERT INTO "Business" ("id", "categories", "name", "nameAr", "branch", "branchAr", "lat", "lng") VALUES
('zara-city-mall', '{exchange}', 'Zara', 'زارا', 'City Mall', 'سيتي مول', 31.97722, 35.83750),
('mango-city-mall', '{exchange}', 'Mango', 'مانجو', 'City Mall', 'سيتي مول', 31.97722, 35.83750),
('hm-abdali-mall', '{exchange}', 'H&M', 'اتش اند ام', 'Abdali Mall', 'العبدلي مول', 31.96361, 35.90828),
('massimo-dutti-abdali-mall', '{exchange}', 'Massimo Dutti', 'ماسيمو دوتي', 'Abdali Mall', 'العبدلي مول', 31.96361, 35.90828),
('bershka-abdali-mall', '{exchange}', 'Bershka', 'بيرشكا', 'Abdali Mall', 'العبدلي مول', 31.96361, 35.90828),
('pull-and-bear-abdali-mall', '{exchange}', 'Pull&Bear', 'بول اند بير', 'Abdali Mall', 'العبدلي مول', 31.96361, 35.90828),
('hm-taj-mall', '{exchange}', 'H&M', 'اتش اند ام', 'Taj Mall, Abdoun', 'تاج مول، عبدون', 31.94270, 35.88660),
('mango-taj-mall', '{exchange}', 'Mango', 'مانجو', 'Taj Mall, Abdoun', 'تاج مول، عبدون', 31.94270, 35.88660),
('lc-waikiki-mecca-mall', '{exchange}', 'LC Waikiki', 'ال سي وايكيكي', 'Mecca Mall', 'مكة مول', 31.97763, 35.84326),
('max-mecca-mall', '{exchange}', 'Max Fashion', 'ماكس', 'Mecca Mall', 'مكة مول', 31.97763, 35.84326),
('abm-care-shmeisani', '{repair}', 'ABM Care (Apple service)', 'ABM كير (صيانة أبل)', 'Grand Center, Shmeisani', 'جراند سنتر، الشميساني', 31.97190, 35.89900),
('arab-business-machine-shmeisani', '{repair}', 'Arab Business Machine (Apple)', 'الآلات التجارية العربية (أبل)', 'Al-Rayyan Tower, Shmeisani', 'برج الريان، الشميساني', 31.97450, 35.89750),
('huawei-service-gardens', '{repair}', 'Huawei Service Center', 'مركز صيانة هواوي', 'Gardens Street', 'شارع الجاردنز', 31.98860, 35.87220),
('huawei-service-abdullah-ghosheh', '{repair}', 'Huawei Service Center', 'مركز صيانة هواوي', 'Abdullah Ghosheh Street', 'شارع عبدالله غوشة', 31.96280, 35.85600),
('huawei-store-queen-rania', '{repair}', 'Huawei Store', 'متجر هواوي', 'Queen Rania Street', 'شارع الملكة رانيا', 31.99300, 35.87300),
('samsung-store-queen-rania', '{repair}', 'Samsung Store', 'متجر سامسونج', 'Queen Rania Street', 'شارع الملكة رانيا', 32.00000, 35.86900),
('samsung-store-al-hashmi', '{repair}', 'Samsung Store (ACI)', 'متجر سامسونج (ACI)', 'Al Hashmi Street', 'شارع الهاشمي', 31.96800, 35.95500),
('smart-buy-queen-rania', '{repair,findItem}', 'Smart Buy', 'سمارت باي', 'Queen Rania Street', 'شارع الملكة رانيا', 31.99000, 35.87400),
('leaders-center-king-abdullah', '{repair,findItem}', 'Leaders Center', 'ليدرز سنتر', 'King Abdullah II Street', 'شارع الملك عبدالله الثاني', 31.98500, 35.84000),
('orange-city-mall', '{repair,findItem}', 'Orange Smart Store', 'متجر أورنج الذكي', 'City Mall', 'سيتي مول', 31.97722, 35.83750),
('carrefour-city-mall', '{findItem}', 'Carrefour', 'كارفور', 'City Mall', 'سيتي مول', 31.97722, 35.83750),
('carrefour-medina-street', '{findItem}', 'Carrefour', 'كارفور', 'Medina Munawwara Street', 'شارع المدينة المنورة', 31.99300, 35.85700),
('cozmo-issa-al-naouri', '{findItem}', 'Cozmo', 'كوزمو', 'Issa Al Na''ouri Street', 'شارع عيسى الناعوري', 31.97600, 35.85500),
('safeway-7th-circle', '{findItem}', 'Safeway', 'سيفوي', '7th Circle', 'الدوار السابع', 31.95600, 35.86750),
('pharmacy-one-sweifieh', '{findItem}', 'Pharmacy 1', 'فارمسي ون', 'Sweifieh', 'الصويفية', 31.95800, 35.86400),
('pharmacy-one-rabieh', '{findItem}', 'Pharmacy 1', 'فارمسي ون', 'Al Rabieh', 'الرابية', 31.98800, 35.88100),
('ikea-airport-road', '{findItem}', 'IKEA', 'ايكيا', 'Airport Road', 'طريق المطار', 31.89300, 35.88800);
