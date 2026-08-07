/*
  Warnings:

  - You are about to drop the column `legalFirstName` on the `users` table. All the data in the column will be lost.
  - You are about to drop the column `legalLastName` on the `users` table. All the data in the column will be lost.
  - You are about to drop the column `verifiedDateOfBirth` on the `users` table. All the data in the column will be lost.

*/
-- AlterTable
ALTER TABLE "kyc_profiles" ADD COLUMN     "legalFirstName" TEXT,
ADD COLUMN     "legalLastName" TEXT,
ADD COLUMN     "verifiedDateOfBirth" TIMESTAMP(3);

-- AlterTable
ALTER TABLE "users" DROP COLUMN "legalFirstName",
DROP COLUMN "legalLastName",
DROP COLUMN "verifiedDateOfBirth";
