import prisma from "@db/index"
import { providerRegistry } from "@providers/ProviderRegistry"
import { wsGateway } from "@websocket/gateway"
import type { ProviderOrderResult } from "@providers/IBrokerProvider"

// ─────────────────────────────────────────────────────────
// Direct order processor — same logic as the queue worker
// but called synchronously. Swapped in for Windows dev
// environment where BullMQ/Redis has TCP stability issues.
// In production (Linux), this is replaced by the queue worker.
// ─────────────────────────────────────────────────────────

export async function processOrder(
  orderId: string,
  accountId: string,
  instrumentId: string,
  symbol: string,
) {
  const order = await prisma.order.findUnique({
    where: { id: orderId },
    include: { instrument: true },
  })

  if (!order) throw new Error(`Order ${orderId} not found`)

  const provider = providerRegistry.getProvider()
  if ("registerSymbol" in provider) {
    (provider as any).registerSymbol(instrumentId, symbol)
  }

  let result: ProviderOrderResult

  try {
    result = await provider.placeOrder(order)
  } catch (err: any) {
    await prisma.order.update({
      where: { id: orderId },
      data: { status: "REJECTED", updatedAt: new Date() },
    })

    await releaseReservedFunds(order, accountId)

    wsGateway.sendToAccount(accountId, "order.status_changed", {
      orderId,
      status: "REJECTED",
      reason: err.message,
    })

    return
  }

  const newStatus = mapStatus(result.status)

  await prisma.order.update({
    where: { id: orderId },
    data: {
      status: newStatus,
      providerOrderId: result.providerOrderId,
      filledQuantity: result.filledQuantity,
      averageFillPrice: result.averageFillPrice,
      updatedAt: new Date(),
    },
  })

  if (result.trades.length > 0) {
    await prisma.trade.createMany({
      data: result.trades.map((t) => ({
        orderId,
        quantity: t.quantity,
        price: t.price,
        fee: t.fee,
        feeCurrency: "XAF",
        executedAt: t.executedAt,
      })),
    })
  }

  if (result.filledQuantity > 0 && result.averageFillPrice) {
    await settleWallet(order, accountId, result)
    await updatePosition(order, accountId, result)
  }

  wsGateway.sendToAccount(accountId, "order.status_changed", {
    orderId,
    status: newStatus,
    filledQuantity: result.filledQuantity,
    averageFillPrice: result.averageFillPrice?.toString() ?? null,
  })

  for (const trade of result.trades) {
    wsGateway.sendToAccount(accountId, "trade.executed", {
      orderId,
      quantity: trade.quantity,
      price: trade.price.toString(),
      fee: trade.fee.toString(),
      executedAt: trade.executedAt,
    })
  }
}

function mapStatus(providerStatus: ProviderOrderResult["status"]) {
  const map: Record<ProviderOrderResult["status"], string> = {
    pending:          "PENDING",
    open:             "OPEN",
    filled:           "FILLED",
    partially_filled: "PARTIALLY_FILLED",
    rejected:         "REJECTED",
  }
  return map[providerStatus] as any
}

async function releaseReservedFunds(order: any, accountId: string) {
  const wallet = await prisma.wallet.findFirst({
    where: { accountId, currency: "XAF" },
  })
  if (!wallet) return

  const reservedAmount = order.limitPrice
    ? order.limitPrice * BigInt(order.quantity)
    : BigInt(0)

  await prisma.wallet.update({
    where: { id: wallet.id },
    data: {
      availableBalance: { increment: reservedAmount },
      reservedBalance: { decrement: reservedAmount },
    },
  })
}

async function settleWallet(
  order: any,
  accountId: string,
  result: ProviderOrderResult,
) {
  const wallet = await prisma.wallet.findFirst({
    where: { accountId, currency: "XAF" },
  })
  if (!wallet) return

  const filledValue = result.averageFillPrice! * BigInt(result.filledQuantity)
  const totalFees = result.trades.reduce((sum, t) => sum + t.fee, BigInt(0))

 if (order.side === "BUY") {
    const originalReservation = order.limitPrice! * BigInt(order.quantity)
    const remainder = originalReservation - filledValue - totalFees

    await prisma.wallet.update({
      where: { id: wallet.id },
      data: {
        reservedBalance: { decrement: originalReservation },
        availableBalance: { increment: remainder > BigInt(0) ? remainder : BigInt(0) },
      },
    })

    await prisma.transaction.create({
      data: {
        walletId: wallet.id,
        type: "TRADE_SETTLEMENT",
        amount: -(filledValue + totalFees),
        currency: "XAF",
        status: "COMPLETED",
        reference: order.id,
      },
    })
  } else {
    await prisma.wallet.update({
      where: { id: wallet.id },
      data: {
        availableBalance: { increment: filledValue - totalFees },
      },
    })

    await prisma.transaction.create({
      data: {
        walletId: wallet.id,
        type: "TRADE_SETTLEMENT",
        amount: filledValue - totalFees,
        currency: "XAF",
        status: "COMPLETED",
        reference: order.id,
      },
    })
  }

  wsGateway.sendToAccount(accountId, "wallet.balance_changed", {
    currency: "XAF",
    availableBalance: wallet.availableBalance.toString(),
    reservedBalance: wallet.reservedBalance.toString(),
  })
}

async function updatePosition(
  order: any,
  accountId: string,
  result: ProviderOrderResult,
) {
  const existing = await prisma.position.findUnique({
    where: {
      accountId_instrumentId: { accountId, instrumentId: order.instrumentId },
    },
  })

  if (order.side === "BUY") {
    if (existing) {
      const totalQty = existing.quantity + result.filledQuantity
      const newAvgCost =
        (existing.averageCost * BigInt(existing.quantity) +
          result.averageFillPrice! * BigInt(result.filledQuantity)) /
        BigInt(totalQty)

      await prisma.position.update({
        where: { id: existing.id },
        data: { quantity: totalQty, averageCost: newAvgCost },
      })
    } else {
      await prisma.position.create({
        data: {
          accountId,
          instrumentId: order.instrumentId,
          quantity: result.filledQuantity,
          averageCost: result.averageFillPrice!,
        },
      })
    }
  } else {
    if (existing) {
      const newQty = existing.quantity - result.filledQuantity
      if (newQty <= 0) {
        await prisma.position.delete({ where: { id: existing.id } })
      } else {
        await prisma.position.update({
          where: { id: existing.id },
          data: { quantity: newQty },
        })
      }
    }
  }

  wsGateway.sendToAccount(accountId, "position.updated", {
    instrumentId: order.instrumentId,
    filledQuantity: result.filledQuantity,
    averageFillPrice: result.averageFillPrice?.toString(),
    side: order.side,
  })
}