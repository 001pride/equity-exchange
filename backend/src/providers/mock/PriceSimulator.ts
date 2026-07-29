import { v4 as uuidv4 } from "uuid"
import type { OrderbookStore } from "./OrderbookStore"

// Generates small random orders on seeded instruments to keep
// prices moving and the orderbook alive during demos.
// Runs on a configurable interval — stops cleanly on shutdown.

export class PriceSimulator {
  private timer: NodeJS.Timeout | null = null

  constructor(
    private readonly store: OrderbookStore,
    private readonly intervalMs: number = 3000,
  ) {}

  start(symbols: string[], seedPrices: Record<string, bigint>): void {
    this.timer = setInterval(() => {
      const symbol = symbols[Math.floor(Math.random() * symbols.length)]
      const basePrice = seedPrices[symbol]
      if (!basePrice) return

      // Drift price ±1% randomly
      const drift = (Math.random() - 0.5) * 0.02
      const bidPrice = this.applyDrift(basePrice, drift - 0.005)
      const askPrice = this.applyDrift(basePrice, drift + 0.005)
      const quantity = Math.floor(Math.random() * 10) + 1

      this.store.addBid(symbol, {
        orderId: uuidv4(),
        accountId: "simulator",
        price: bidPrice,
        quantity,
        remainingQuantity: quantity,
        timestamp: Date.now(),
      })

      this.store.addAsk(symbol, {
        orderId: uuidv4(),
        accountId: "simulator",
        price: askPrice,
        quantity,
        remainingQuantity: quantity,
        timestamp: Date.now(),
      })
    }, this.intervalMs)
  }

  stop(): void {
    if (this.timer) {
      clearInterval(this.timer)
      this.timer = null
    }
  }

  private applyDrift(base: bigint, drift: number): bigint {
    const factor = 1 + drift
    return BigInt(Math.round(Number(base) * factor))
  }
}