import { EventEmitter } from "events"
import { v4 as uuidv4 } from "uuid"
import type { Order } from "@prisma/client"
import type { OrderbookStore, OrderbookEntry } from "./OrderbookStore"
import type { ProviderOrderResult, ProviderTrade } from "../IBrokerProvider"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"

export interface MatchEvent {
  orderId: string
  result: ProviderOrderResult
}

export class MatchingEngine extends EventEmitter {
  constructor(private readonly store: OrderbookStore) {
    super()
  }

  process(order: Order): ProviderOrderResult {
    const symbol = order.instrumentId // resolved to symbol by MockAdapter before calling
    const isBuy = order.side === "BUY"

    if (order.type === "MARKET") {
      return this.processMarketOrder(order, symbol, isBuy)
    } else {
      return this.processLimitOrder(order, symbol, isBuy)
    }
  }

  private processMarketOrder(
    order: Order,
    symbol: string,
    isBuy: boolean,
  ): ProviderOrderResult {
    const counterSide = isBuy
      ? this.store.getAsks(symbol)
      : this.store.getBids(symbol)

    if (counterSide.length === 0) {
      throw new EXSError(
        EXSErrorCode.INSUFFICIENT_LIQUIDITY,
        "No liquidity available for market order.",
        { symbol },
        422,
      )
    }

    return this.fillAgainstBook(order, symbol, isBuy, counterSide, null)
  }

  private processLimitOrder(
    order: Order,
    symbol: string,
    isBuy: boolean,
  ): ProviderOrderResult {
    const limitPrice = order.limitPrice!
    const counterSide = isBuy
      ? this.store.getAsks(symbol)
      : this.store.getBids(symbol)

    // Check if limit order crosses the spread (aggressive — matches immediately)
    const canMatch = isBuy
      ? counterSide.length > 0 && counterSide[0].price <= limitPrice
      : counterSide.length > 0 && counterSide[0].price >= limitPrice

    if (canMatch) {
      return this.fillAgainstBook(order, symbol, isBuy, counterSide, limitPrice)
    }

    // Passive — order rests on the book
    const entry: OrderbookEntry = {
      orderId: order.id,
      accountId: order.accountId,
      price: limitPrice,
      quantity: order.quantity,
      remainingQuantity: order.quantity,
      timestamp: Date.now(),
    }

    if (isBuy) {
      this.store.addBid(symbol, entry)
    } else {
      this.store.addAsk(symbol, entry)
    }

    return {
      providerOrderId: order.id,
      status: "open",
      filledQuantity: 0,
      averageFillPrice: null,
      trades: [],
      timestamp: new Date(),
    }
  }

  private fillAgainstBook(
    order: Order,
    symbol: string,
    isBuy: boolean,
    counterEntries: OrderbookEntry[],
    limitPrice: bigint | null,
  ): ProviderOrderResult {
    const trades: ProviderTrade[] = []
    let remainingQuantity = order.quantity
    let totalValue = BigInt(0)

    // Work through counter side entries until filled or exhausted
    for (const entry of [...counterEntries]) {
      if (remainingQuantity === 0) break

      // Check limit price constraint
      if (limitPrice !== null) {
        const priceOk = isBuy
          ? entry.price <= limitPrice
          : entry.price >= limitPrice
        if (!priceOk) break
      }

      // Self-match prevention
      if (entry.accountId === order.accountId) continue

      const fillQty = Math.min(remainingQuantity, entry.remainingQuantity)
      const fillPrice = entry.price
      const fee = this.calculateFee(fillQty, fillPrice)

      trades.push({
        providerTradeId: uuidv4(),
        quantity: fillQty,
        price: fillPrice,
        fee,
        feeCurrency: "XAF",
        executedAt: new Date(),
      })

      totalValue += fillPrice * BigInt(fillQty)
      remainingQuantity -= fillQty
      entry.remainingQuantity -= fillQty

      // Remove fully consumed entries from the book
      if (entry.remainingQuantity === 0) {
        if (isBuy) {
          this.store.removeAsk(symbol, entry.orderId)
        } else {
          this.store.removeBid(symbol, entry.orderId)
        }
      }
    }

    const filledQuantity = order.quantity - remainingQuantity
    const averageFillPrice =
      filledQuantity > 0 ? totalValue / BigInt(filledQuantity) : null

    const status =
      filledQuantity === 0
        ? "open"
        : filledQuantity < order.quantity
        ? "partially_filled"
        : "filled"

    const result: ProviderOrderResult = {
      providerOrderId: order.id,
      status,
      filledQuantity,
      averageFillPrice,
      trades,
      timestamp: new Date(),
    }

    this.emit("order.matched", { orderId: order.id, result } as MatchEvent)
    return result
  }

  cancel(symbol: string, orderId: string, side: "BUY" | "SELL"): void {
    if (side === "BUY") {
      this.store.removeBid(symbol, orderId)
    } else {
      this.store.removeAsk(symbol, orderId)
    }
    this.emit("order.cancelled", { orderId })
  }

  // Simple fee: 0.5% of trade value, minimum 100 XAF
  private calculateFee(quantity: number, price: bigint): bigint {
    const value = price * BigInt(quantity)
    const fee = value * BigInt(5) / BigInt(1000)
    return fee < BigInt(100) ? BigInt(100) : fee
  }
}