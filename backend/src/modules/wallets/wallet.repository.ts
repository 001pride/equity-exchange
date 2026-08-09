import prisma from "@db/index"
import type { Currency } from "@prisma/client"

export function findWalletsByAccount(accountId: string) {
  return prisma.wallet.findMany({
    where: { accountId },
  })
}

export function findWalletByAccountAndCurrency(accountId: string, currency: Currency) {
  return prisma.wallet.findUnique({
    where: { accountId_currency: { accountId, currency } },
  })
}

export function findTransactionsByWallet(walletId: string, limit: number = 50) {
  return prisma.transaction.findMany({
    where: { walletId },
    orderBy: { createdAt: "desc" },
    take: limit,
  })
}

export function findAllTransactionsByAccount(accountId: string, limit: number = 50) {
  return prisma.transaction.findMany({
    where: { wallet: { accountId } },
    orderBy: { createdAt: "desc" },
    take: limit,
    include: { wallet: { select: { currency: true } } },
  })
}