import prisma from "@db/index"
import { EXSError, EXSErrorCode, HTTP_STATUS } from "@errors/errorTaxonomy"
import * as walletRepository from "./wallet.repository"
import type { Currency } from "@prisma/client"

export async function getWallets(accountId: string) {
  const wallets = await walletRepository.findWalletsByAccount(accountId)

  if (!wallets.length) {
    throw new EXSError(
      EXSErrorCode.WALLET_NOT_FOUND,
      "No wallets found for this account.",
      { accountId },
      HTTP_STATUS[EXSErrorCode.WALLET_NOT_FOUND],
    )
  }

  // Serialize BigInt to string for JSON response
  return wallets.map((w) => ({
    id: w.id,
    currency: w.currency,
    availableBalance: w.availableBalance.toString(),
    reservedBalance: w.reservedBalance.toString(),
    totalBalance: (w.availableBalance + w.reservedBalance).toString(),
    updatedAt: w.updatedAt,
  }))
}

export async function getTransactions(accountId: string, limit?: number) {
  const transactions = await walletRepository.findAllTransactionsByAccount(
    accountId,
    limit ?? 50,
  )

  return transactions.map((t) => ({
    id: t.id,
    type: t.type,
    amount: t.amount.toString(),
    currency: t.currency,
    status: t.status,
    reference: t.reference,
    provider: t.provider,
    createdAt: t.createdAt,
  }))
}

// Mock deposit — credits wallet directly, no real MoMo call
// Used for demo purposes. Replace with real MoMo integration later.
export async function mockDeposit(
  accountId: string,
  amount: number,
  currency: Currency = "XAF",
) {
  if (amount <= 0) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      "Deposit amount must be greater than zero.",
      { amount },
      400,
    )
  }

  const wallet = await walletRepository.findWalletByAccountAndCurrency(
    accountId,
    currency,
  )

  if (!wallet) {
    throw new EXSError(
      EXSErrorCode.WALLET_NOT_FOUND,
      `No ${currency} wallet found for this account.`,
      { accountId, currency },
      HTTP_STATUS[EXSErrorCode.WALLET_NOT_FOUND],
    )
  }

  const depositAmount = BigInt(amount)

  // Credit available balance
  const updated = await prisma.wallet.update({
    where: { id: wallet.id },
    data: {
      availableBalance: { increment: depositAmount },
    },
  })

  // Write transaction record
  await prisma.transaction.create({
    data: {
      walletId: wallet.id,
      type: "DEPOSIT",
      amount: depositAmount,
      currency,
      status: "COMPLETED",
      reference: `MOCK-DEP-${Date.now()}`,
      provider: "mock_momo",
      metadata: { note: "Simulated deposit for demo purposes" },
    },
  })

  return {
    walletId: wallet.id,
    currency,
    depositedAmount: depositAmount.toString(),
    newAvailableBalance: updated.availableBalance.toString(),
  }
}

export async function mockWithdraw(
  accountId: string,
  amount: number,
  currency: Currency = "XAF",
) {
  if (amount <= 0) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      "Withdrawal amount must be greater than zero.",
      { amount },
      400,
    )
  }

  const wallet = await walletRepository.findWalletByAccountAndCurrency(
    accountId,
    currency,
  )

  if (!wallet) {
    throw new EXSError(
      EXSErrorCode.WALLET_NOT_FOUND,
      `No ${currency} wallet found for this account.`,
      { accountId, currency },
      HTTP_STATUS[EXSErrorCode.WALLET_NOT_FOUND],
    )
  }

  const withdrawAmount = BigInt(amount)

  if (wallet.availableBalance < withdrawAmount) {
    throw new EXSError(
      EXSErrorCode.INSUFFICIENT_FUNDS,
      "Insufficient available balance for withdrawal.",
      {
        requested: withdrawAmount.toString(),
        available: wallet.availableBalance.toString(),
      },
      400,
    )
  }

  const updated = await prisma.wallet.update({
    where: { id: wallet.id },
    data: {
      availableBalance: { decrement: withdrawAmount },
    },
  })

  await prisma.transaction.create({
    data: {
      walletId: wallet.id,
      type: "WITHDRAWAL",
      amount: -withdrawAmount,
      currency,
      status: "COMPLETED",
      reference: `MOCK-WD-${Date.now()}`,
      provider: "mock_momo",
      metadata: { note: "Simulated withdrawal for demo purposes" },
    },
  })

  return {
    walletId: wallet.id,
    currency,
    withdrawnAmount: withdrawAmount.toString(),
    newAvailableBalance: updated.availableBalance.toString(),
  }
}