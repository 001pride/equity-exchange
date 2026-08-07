import { Worker, Job } from "bullmq"
import prisma from "@db/index"
import { providerRegistry } from "@providers/ProviderRegistry"
import { wsGateway } from "@websocket/gateway"
import { redisConnection, type OrderJobPayload } from "./index"
import type { ProviderOrderResult } from "@providers/IBrokerProvider"

// ─────────────────────────────────────────────────────────────────────────────
// Order Worker
//
// Picks up order jobs from the queue and drives them through the full
// execution lifecycle:
// 1. Fetch order + instrument from DB
// 2. Call active provider adapter
// 3. Process result — update order, write trades, update position
// 4. Settle wallet — release reserved funds or consume them
// 5. Emit WebSocket event to the client
// ─────────────────────────────────────────────────────────────────────────────

export function startOrderWorker() {
  const worker = new Worker<OrderJobPayload>(
    "orders",
    async (job: Job<OrderJobPayload>) => {
      const { orderId, accountId, symbol } = job.data

      // 1. Fetch order from DB
      const order = await prisma.order.findUnique({
        where: { id: orderId },
        include: { instrument: true },
      })

      if (!order) {
        throw new Error(`Order ${orderId} not found in DB`)
      }

      // Register symbol mapping on MockAdapter so it can resolve
      // the instrument UUID to a ticker symbol
      const provider = providerRegistry.getProvider()
      if ("registerSymbol" in provider) {
        (provider as any).registerSymbol(order.instrumentId, symbol)
      }

      let result: ProviderOrderResult

      try {
        // 2. Call the active provider adapter
        result = await provider.placeOrder(order)
      } catch (err: any) {
        // Provider rejected the order — mark as rejected in DB
        await prisma.order.update({
          where: { id: orderId },
          data: {
            status: "REJECTED",
            updatedAt: new Date(),
          },
        })

        // Release reserved funds back to available
        await releaseReservedFunds(order, accountId)

        // Notify client
        wsGateway.sendToAccount(accountId, "order.status_changed", {
          orderId,
          status: "REJECTED",
          reason: err.message,
        })

        return
      }

      // 3. Update order status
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

      // 4. Write trade records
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

      // 5. Settle wallet and update position if any fills occurred
      if (result.filledQuantity > 0 && result.averageFillPrice) {
        await settleWallet(order, accountId, result)
        await updatePosition(order, accountId, result)
      } else if (result.status === "open") {
        // Order is resting on the book — funds stay reserved
        // Nothing to settle yet
      }

      // 6. Notify client via WebSocket
      wsGateway.sendToAccount(accountId, "order.status_changed", {
        orderId,
        status: newStatus,
        filledQuantity: result.filledQuantity,
        averageFillPrice: result.averageFillPrice?.toString() ?? null,
      })

      if (result.trades.length > 0) {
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
    },
    { 
    connection: redisConnection, 
    concurrency: 5,
    settings: {
      backoffStrategy: (attemptsMade: number) => {
        return Math.min(attemptsMade * 200, 2000)
      }
    }
  },
  )

  worker.on("failed", (job, err) => {
    console.error(`Order job ${job?.id} failed:`, err.message)
  })

  worker.on("completed", (job) => {
    console.log(`Order job ${job.id} completed`)
  })

  return worker
}

// ─────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────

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

  const filledValue =
    result.averageFillPrice! * BigInt(result.filledQuantity)

  const totalFees = result.trades.reduce(
    (sum, t) => sum + t.fee,
    BigInt(0),
  )

  if (order.side === "BUY") {
    // Consume reserved funds — deduct filled value + fees
    await prisma.wallet.update({
      where: { id: wallet.id },
      data: {
        reservedBalance: { decrement: filledValue + totalFees },
      },
    })

    // Write settlement transaction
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
    // SELL — credit proceeds to available balance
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

  // Notify client of balance change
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
      accountId_instrumentId: {
        accountId,
        instrumentId: order.instrumentId,
      },
    },
  })

  if (order.side === "BUY") {
    if (existing) {
      // Recalculate weighted average cost
      const totalQty = existing.quantity + result.filledQuantity
      const newAvgCost =
        (existing.averageCost * BigInt(existing.quantity) +
          result.averageFillPrice! * BigInt(result.filledQuantity)) /
        BigInt(totalQty)

      await prisma.position.update({
        where: { id: existing.id },
        data: {
          quantity: totalQty,
          averageCost: newAvgCost,
        },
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
    // SELL — reduce position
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