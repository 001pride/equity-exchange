import { EventEmitter } from "events"

export interface OrderbookEntry {
  orderId: string
  accountId: string
  price: bigint
  quantity: number
  remainingQuantity: number
  timestamp: number
}

export interface OrderbookSnapshot {
  symbol: string
  bids: { price: bigint; quantity: number; orderCount: number }[]
  asks: { price: bigint; quantity: number; orderCount: number }[]
  timestamp: Date
}

export class OrderbookStore extends EventEmitter {
  // symbol → sorted bid entries (descending price)
  private bids: Map<string, OrderbookEntry[]> = new Map()
  // symbol → sorted ask entries (ascending price)
  private asks: Map<string, OrderbookEntry[]> = new Map()

  private ensureSymbol(symbol: string): void {
    if (!this.bids.has(symbol)) this.bids.set(symbol, [])
    if (!this.asks.has(symbol)) this.asks.set(symbol, [])
  }

  addBid(symbol: string, entry: OrderbookEntry): void {
    this.ensureSymbol(symbol)
    const bids = this.bids.get(symbol)!
    bids.push(entry)
    // Sort descending — best bid (highest price) first
    bids.sort((a, b) =>
      b.price > a.price ? 1 : b.price < a.price ? -1 : a.timestamp - b.timestamp
    )
    this.emit("orderbook.updated", symbol)
  }

  addAsk(symbol: string, entry: OrderbookEntry): void {
    this.ensureSymbol(symbol)
    const asks = this.asks.get(symbol)!
    asks.push(entry)
    // Sort ascending — best ask (lowest price) first
    asks.sort((a, b) =>
      a.price > b.price ? 1 : a.price < b.price ? -1 : a.timestamp - b.timestamp
    )
    this.emit("orderbook.updated", symbol)
  }

  removeBid(symbol: string, orderId: string): void {
    const bids = this.bids.get(symbol) ?? []
    this.bids.set(symbol, bids.filter(b => b.orderId !== orderId))
    this.emit("orderbook.updated", symbol)
  }

  removeAsk(symbol: string, orderId: string): void {
    const asks = this.asks.get(symbol) ?? []
    this.asks.set(symbol, asks.filter(a => a.orderId !== orderId))
    this.emit("orderbook.updated", symbol)
  }

  getBestBid(symbol: string): OrderbookEntry | null {
    return this.bids.get(symbol)?.[0] ?? null
  }

  getBestAsk(symbol: string): OrderbookEntry | null {
    return this.asks.get(symbol)?.[0] ?? null
  }

  getBids(symbol: string): OrderbookEntry[] {
    return this.bids.get(symbol) ?? []
  }

  getAsks(symbol: string): OrderbookEntry[] {
    return this.asks.get(symbol) ?? []
  }

  getSnapshot(symbol: string): OrderbookSnapshot {
    const bids = this.getBids(symbol)
    const asks = this.getAsks(symbol)

    // Aggregate by price level
    const aggregateLevels = (entries: OrderbookEntry[]) => {
      const levels = new Map<bigint, { quantity: number; orderCount: number }>()
      for (const entry of entries) {
        const existing = levels.get(entry.price)
        if (existing) {
          existing.quantity += entry.remainingQuantity
          existing.orderCount++
        } else {
          levels.set(entry.price, {
            quantity: entry.remainingQuantity,
            orderCount: 1,
          })
        }
      }
      return Array.from(levels.entries()).map(([price, data]) => ({
        price,
        quantity: data.quantity,
        orderCount: data.orderCount,
      }))
    }

    return {
      symbol,
      bids: aggregateLevels(bids),
      asks: aggregateLevels(asks),
      timestamp: new Date(),
    }
  }

  getLastPrice(symbol: string): bigint | null {
    const bestBid = this.getBestBid(symbol)
    const bestAsk = this.getBestAsk(symbol)
    if (!bestBid || !bestAsk) return null
    return (bestBid.price + bestAsk.price) / BigInt(2)
  }

  knownSymbols(): string[] {
    return Array.from(this.bids.keys())
  }
}