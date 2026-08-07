import prisma from "@db/index"
import type { Language } from "@prisma/client"

export function findUserByPhone(phoneNumber: string) {
  return prisma.user.findUnique({ where: { phoneNumber } })
}

export function findUserById(id: string) {
  return prisma.user.findUnique({
    where: { id },
    include: { accounts: true },
  })
}

export async function createUserWithAccountAndWallet(data: {
 
  phoneNumber: string
  passwordHash: string
  email?: string
  firstName: string
  lastName: string
  dateOfBirth: Date
}) {
  return prisma.$transaction(async (tx) => {
    const user = await tx.user.create({
      data: {
        phoneNumber: data.phoneNumber,
        email: data.email,
        passwordHash: data.passwordHash,
        firstName: data.firstName,
        lastName: data.lastName,
        dateOfBirth: data.dateOfBirth,
      },
    })

    const account = await tx.account.create({
      data: {
        userId: user.id,
        accountNumber: generateAccountNumber(),
        type: "INDIVIDUAL",
        status: "ACTIVE",
        baseCurrency: "XAF",
      },
    })

    await tx.wallet.create({
      data: {
        accountId: account.id,
        currency: "XAF",
        availableBalance: 0,
        reservedBalance: 0,
      },
    })

    return { user, account }
  })
}

// Placeholder generator — collision risk is negligible at dev volume
// but this is NOT production-safe. Replace with a proper sequential
// or checksummed scheme before going live.
function generateAccountNumber(): string {
  return "EXS-" + Math.floor(100000000 + Math.random() * 900000000).toString()
}

export function findUserByEmail(email: string) {
  return prisma.user.findUnique({ where: { email } })
}

export function updateUserProfile(userId: string, data: { preferredLanguage?: Language; email?: string }) {
  return prisma.user.update({ where: { id: userId }, data })
}

export function updateUserPhone(userId: string, phoneNumber: string) {
  return prisma.user.update({ where: { id: userId }, data: { phoneNumber } })
}

export function updateUserPassword(userId: string, passwordHash: string) {
  return prisma.user.update({ where: { id: userId }, data: { passwordHash } })
}