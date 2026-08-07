-- AlterTable
ALTER TABLE "users" ADD COLUMN     "dateOfBirth" TIMESTAMP(3),
ADD COLUMN     "firstName" TEXT,
ADD COLUMN     "lastName" TEXT,
ADD COLUMN     "legalFirstName" TEXT,
ADD COLUMN     "legalLastName" TEXT,
ADD COLUMN     "verifiedDateOfBirth" TIMESTAMP(3),
ALTER COLUMN "preferredLanguage" SET DEFAULT 'EN';
