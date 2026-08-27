import { v4 as uuidv4 } from "uuid"
import prisma from "@db/index"
import { orderQueue } from "@queue/index"
import { providerRegistry } from "@providers/ProviderRegistry"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"
import { processOrder } from "@queue/processor"

export interface PlaceOrderInput {
  accountId: string
  instrumentId: string
  symbol: string
  side: "BUY" | "SELL"
  type: "MARKET" | "LIMIT"
  quantity: number
  limitPrice?: bigint
  idempotencyKey: string
}

export class OrderService {

  async placeOrder(input: PlaceOrderInput) {
    const {
      accountId,
      instrumentId,
      symbol,
      side,
      type,
      quantity,
      limitPrice,
      idempotencyKey,
    } = input

    // ── 1. Idempotency check ───────────────────────────────
    const existing = await prisma.order.findUnique({
      where: { idempotencyKey },
    })
    if (existing) {
      return { orderId: existing.id, status: existing.status }
    }

    // ── 2. Validate instrument ─────────────────────────────
    const instrument = await prisma.instrument.findUnique({
      where: { id: instrumentId },
    })
    if (!instrument) {
      throw new EXSError(
        EXSErrorCode.INSTRUMENT_NOT_FOUND,
        `Instrument ${instrumentId} not found.`,
        { instrumentId },
        404,
      )
    }
    if (!instrument.isActive) {
      throw new EXSError(
        EXSErrorCode.INSTRUMENT_NOT_ACTIVE,
        `Instrument ${instrument.symbol} is not actively traded.`,
        { symbol: instrument.symbol },
        422,
      )
    }

    // ── 3. Lot size validation ─────────────────────────────
    if (quantity % instrument.lotSize !== 0) {
      throw new EXSError(
        EXSErrorCode.QUANTITY_BELOW_LOT_SIZE,
        `Quantity must be a multiple of lot size (${instrument.lotSize}).`,
        { quantity, lotSize: instrument.lotSize },
        400,
      )
    }

    // ── 4. Limit order must have a price ───────────────────
    if (type === "LIMIT" && !limitPrice) {
      throw new EXSError(
        EXSErrorCode.VALIDATION_ERROR,
        "Limit orders require a limit price.",
        {},
        400,
      )
    }

    // ── 5. Provider capabilities check ────────────────────
    const capabilities = providerRegistry.getActiveCapabilities()
    if (type === "MARKET" && !capabilities.supportsMarketOrders) {
      throw new EXSError(
        EXSErrorCode.PROVIDER_NOT_SUPPORTED,
        "Active provider does not support market orders.",
        { provider: capabilities.name },
        422,
      )
    }

    // ── 6. Account check ───────────────────────────────────
    const account = await prisma.account.findUnique({
      where: { id: accountId },
    })
    if (!account) {
      throw new EXSError(
        EXSErrorCode.ACCOUNT_NOT_FOUND,
        "Account not found.",
        { accountId },
        404,
      )
    }
    if (account.status !== "ACTIVE") {
      throw new EXSError(
        EXSErrorCode.ACCOUNT_RESTRICTED,
        "Account is not active.",
        { accountId, status: account.status },
        403,
      )
    }

    // ── 7. Wallet check ────────────────────────────────────
    const wallet = await prisma.wallet.findFirst({
      where: { accountId, currency: "XAF" },
    })
    if (!wallet) {
      throw new EXSError(
        EXSErrorCode.WALLET_NOT_FOUND,
        "No XAF wallet found for this account.",
        { accountId },
        404,
      )
    }

    // ── 8. Funds / position check ──────────────────────────
    if (side === "BUY") {
      const estimatedCost = limitPrice
        ? limitPrice * BigInt(quantity)
        : BigInt(0) // market orders: we skip pre-check, fill price unknown

      if (limitPrice && wallet.availableBalance < estimatedCost) {
        throw new EXSError(
          EXSErrorCode.INSUFFICIENT_FUNDS,
          "Insufficient available balance.",
          {
            required: estimatedCost.toString(),
            available: wallet.availableBalance.toString(),
          },
          400,
        )
      }

      // Reserve funds for limit buy
      if (limitPrice) {
        await prisma.wallet.update({
          where: { id: wallet.id },
          data: {
            availableBalance: { decrement: estimatedCost },
            reservedBalance: { increment: estimatedCost },
          },
        })
      }
    } else {
      // SELL — check position
      const position = await prisma.position.findUnique({
        where: {
          accountId_instrumentId: { accountId, instrumentId },
        },
      })
      if (!position || position.quantity < quantity) {
        throw new EXSError(
          EXSErrorCode.INSUFFICIENT_POSITION,
          "Insufficient position to sell.",
          {
            required: quantity,
            available: position?.quantity ?? 0,
          },
          400,
        )
      }
    }

    // ── 9. Write order to DB ───────────────────────────────
    const order = await prisma.order.create({
      data: {
        id: uuidv4(),
        accountId,
        instrumentId,
        side,
        type,
        quantity,
        limitPrice: limitPrice ?? null,
        status: "PENDING",
        provider: providerRegistry.getActiveCapabilities().name,
        idempotencyKey,
      },
    })

    // ── 10. Process directly (queue bypassed for Windows dev env)
    // In production on Linux, swap this back to orderQueue.add()
    setImmediate(async () => {
      await processOrder(order.id, accountId, instrumentId, symbol)
    })

    return { orderId: order.id, status: "PENDING" }
  }

  async cancelOrder(orderId: string, accountId: string) {
    const order = await prisma.order.findUnique({
      where: { id: orderId },
    })

    if (!order) {
      throw new EXSError(
        EXSErrorCode.ORDER_NOT_FOUND,
        "Order not found.",
        { orderId },
        404,
      )
    }

    if (order.accountId !== accountId) {
      throw new EXSError(
        EXSErrorCode.FORBIDDEN,
        "You do not have permission to cancel this order.",
        {},
        403,
      )
    }

    if (!["PENDING", "OPEN", "PARTIALLY_FILLED"].includes(order.status)) {
      throw new EXSError(
        EXSErrorCode.ORDER_NOT_CANCELLABLE,
        `Order cannot be cancelled in status ${order.status}.`,
        { status: order.status },
        422,
      )
    }

    // Cancel on provider
    const provider = providerRegistry.getProvider()
    await provider.cancelOrder(orderId, order.providerOrderId ?? orderId)

    // Release reserved funds
    if (order.side === "BUY" && order.limitPrice) {
      const remainingQty = order.quantity - order.filledQuantity
      const releaseAmount = order.limitPrice * BigInt(remainingQty)

      const wallet = await prisma.wallet.findFirst({
        where: { accountId, currency: "XAF" },
      })
      if (wallet) {
        await prisma.wallet.update({
          where: { id: wallet.id },
          data: {
            availableBalance: { increment: releaseAmount },
            reservedBalance: { decrement: releaseAmount },
          },
        })
      }
    }

    await prisma.order.update({
      where: { id: orderId },
      data: { status: "CANCELLED", updatedAt: new Date() },
    })

    return { orderId, status: "CANCELLED" }
  }

  async getOrder(orderId: string, accountId: string) {
    const order = await prisma.order.findUnique({
      where: { id: orderId },
      include: { trades: true, instrument: true },
    })

    if (!order) {
      throw new EXSError(
        EXSErrorCode.ORDER_NOT_FOUND,
        "Order not found.",
        { orderId },
        404,
      )
    }

    if (order.accountId !== accountId) {
      throw new EXSError(
        EXSErrorCode.FORBIDDEN,
        "You do not have permission to view this order.",
        {},
        403,
      )
    }

    return this.serializeOrder(order)
  }

  async listOrders(accountId: string, status?: string) {
    const orders = await prisma.order.findMany({
      where: {
        accountId,
        ...(status ? { status: status as any } : {}),
      },
      include: { instrument: true, trades: true },
      orderBy: { createdAt: "desc" },
    })

    return orders.map((o) => this.serializeOrder(o))
  }

  private serializeOrder(order: any) {
    if (!order) return order
    return {
      ...order,
      limitPrice: order.limitPrice != null ? order.limitPrice.toString() : null,
      averageFillPrice:
        order.averageFillPrice != null ? order.averageFillPrice.toString() : null,
      trades:
        order.trades?.map((t: any) => ({
          ...t,
          price: t.price != null ? t.price.toString() : "0",
          fee: t.fee != null ? t.fee.toString() : "0",
        })) ?? [],
    }
  }
}

export const orderService = new OrderService()