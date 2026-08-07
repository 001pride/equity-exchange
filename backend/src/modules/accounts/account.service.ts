import * as accountRepository from "./account.repository"
import { EXSError, EXSErrorCode, HTTP_STATUS } from "@errors/errorTaxonomy"

export async function getMyAccount(accountId: string) {
  const account = await accountRepository.findAccountWithWallets(accountId)

  if (!account) {
    throw new EXSError(
      EXSErrorCode.ACCOUNT_NOT_FOUND,
      "Account not found.",
      {},
      HTTP_STATUS[EXSErrorCode.ACCOUNT_NOT_FOUND],
    )
  }

  return {
    id: account.id,
    accountNumber: account.accountNumber,
    type: account.type,
    status: account.status,
    baseCurrency: account.baseCurrency,
    createdAt: account.createdAt,
    wallets: account.wallets.map((w) => ({
      currency: w.currency,
      availableBalance: w.availableBalance.toString(),
      reservedBalance: w.reservedBalance.toString(),
    })),
  }
}