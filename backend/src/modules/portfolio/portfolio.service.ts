import * as portfolioRepository from "./portfolio.repository"

export async function getPositions(accountId: string) {
  const positions = await portfolioRepository.findPositionsByAccountId(accountId)

  return positions.map((p) => ({
    id: p.id,
    instrumentId: p.instrumentId,
    symbol: p.instrument.symbol,
    name: p.instrument.name,
    quantity: p.quantity,
    averageCost: p.averageCost.toString(),
    updatedAt: p.updatedAt,
  }))
}

export async function getTransactions(accountId: string) {
  const transactions = await portfolioRepository.findTransactionsByAccountId(accountId)

  return transactions.map((t) => ({
    id: t.id,
    type: t.type,
    amount: t.amount.toString(),
    currency: t.currency,
    status: t.status,
    reference: t.reference,
    createdAt: t.createdAt,
  }))
}