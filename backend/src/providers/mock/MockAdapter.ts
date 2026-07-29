import { EventEmitter } from "events"
import { v4 as uuidv4 } from "uuid"
import type { Order, Instrument } from "@prisma/client"
import type {
  IBrokerProvider,
  ProviderCapabilities,
  Quote,
  Orderbook,
  ProviderOrderResult,
  ProviderPosition,
  AccountSummary,
} from "../IBrokerProvider"
import { OrderbookStore } from "./OrderbookStore"
import { MatchingEngine } from "./MatchingEngine"
import { PriceSimulator } from "./PriceSimulator"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"

// Seeded BVMAC-style instruments with realistic XAF prices
const SEEDED_INSTRUMENTS: Pick<
  Instrument,
  "symbol" | "name" | "exchange" | "currency" | "isin" | "sector" | "lotSize"
>[] = [
  {
    symbol: "SNI",
    name: "Société Nationale d'Investissement",
    exchange: "BVMAC",
    currency: "XAF",
    isin: "CM0000000001",
    sector: "Finance",
    lotSize: 1,
  },
  {
    symbol: "SEMC",
    name: "Société des Eaux Minérales du Cameroun",
    exchange: "BVMAC",
    currency: "XAF",
    isin: "CM0000000002",
    sector: "Consumer Goods",
    lotSize: 1,
  },
  {
    symbol: "SAFACAM",
    name: "Société Africaine Forestière et Agricole du Cameroun",
    exchange: "BVMAC",
    currency: "XAF",
    isin: "CM0000000003",
    sector: "Agriculture",
    lotSize: 1,
  },
  {
    symbol: "SOCAPALM",
    name: "Société Camerounaise de Palmeraies",
    exchange: "BVMAC",
    currency: "XAF",
    isin: "CM0000000004",
    sector: "Agriculture",
    lotSize: 1,
  },
  {
    symbol: "NDLC",
    name: "Ndlc Finance",
    exchange: "BVMAC",
    currency: "XAF",
    isin: "CM0000000005",
    sector: "Finance",
    lotSize: 1,
  },
]

// Seed prices in XAF (stored as integers — no decimals)
const SEED_PRICES: Record<string, bigint> = {
  SNI:      BigInt(55000),
  SEMC:     BigInt(32000),
  SAFACAM:  BigInt(18500),
  SOCAPALM: BigInt(24000),
  NDLC:     BigInt(9800),
}

export class MockAdapter extends EventEmitter implements IBrokerProvider {
  private readonly store: OrderbookStore
  private readonly engine: MatchingEngine
  private readonly simulator: PriceSimulator
  // symbol lookup by instrument id — populated when orders come in
  private readonly symbolMap: Map<string, string> = new Map()

  constructor() {
    super()
    this.store = new OrderbookStore()
    this.engine = new MatchingEngine(this.store)
    this.simulator = new PriceSimulator(this.store)

    this.seedOrderbook()
    this.simulator.start(
      Object.keys(SEED_PRICES),
      SEED_PRICES,
    )

    // Bubble engine events up through the adapter
    this.engine.on("order.matched", (data) => this.emit("order.matched", data))
    this.engine.on("order.cancelled", (data) => this.emit("order.cancelled", data))
    this.store.on("orderbook.updated", (symbol) => this.emit("orderbook.updated", symbol))
  }

  getProviderInfo(): ProviderCapabilities {
    return {
      name: "mock",
      version: "1.0.0",
      supportsMarketOrders: true,
      supportsLimitOrders: true,
      supportsOrderbook: true,
      supportsRealTimePrices: true,
      supportsCancellation: true,
      supportsPartialFills: true,
      settlementDays: 0,
      tradingHours: null,
    }
  }

  async healthCheck(): Promise<boolean> {
    return true
  }

  async getInstruments(): Promise<typeof SEEDED_INSTRUMENTS> {
    return SEEDED_INSTRUMENTS
  }

  async getQuote(symbol: string): Promise<Quote> {
    this.assertKnownSymbol(symbol)
    const bestBid = this.store.getBestBid(symbol)
    const bestAsk = this.store.getBestAsk(symbol)
    const lastPrice = this.store.getLastPrice(symbol) ?? SEED_PRICES[symbol]

    return {
      symbol,
      bid: bestBid?.price ?? SEED_PRICES[symbol],
      ask: bestAsk?.price ?? SEED_PRICES[symbol],
      lastPrice,
      volume: 0,
      timestamp: new Date(),
    }
  }

  async getOrderbook(symbol: string): Promise<Orderbook> {
    this.assertKnownSymbol(symbol)
    const snapshot = this.store.getSnapshot(symbol)
    return {
      symbol: snapshot.symbol,
      bids: snapshot.bids,
      asks: snapshot.asks,
      timestamp: snapshot.timestamp,
    }
  }

  async placeOrder(order: Order): Promise<ProviderOrderResult> {
    // Order's instrumentId is a UUID — we need the symbol
    // In real flow, OrderService resolves and passes symbol via order metadata
    // For now we look it up from our symbol map or fall back to instrumentId
    const symbol = this.symbolMap.get(order.instrumentId) ?? order.instrumentId
    this.assertKnownSymbol(symbol)

    // Inject symbol into a copy so MatchingEngine can use it
    const orderWithSymbol = { ...order, instrumentId: symbol }
    return this.engine.process(orderWithSymbol)
  }

  registerSymbol(instrumentId: string, symbol: string): void {
    this.symbolMap.set(instrumentId, symbol)
  }

  async cancelOrder(orderId: string, _providerOrderId: string): Promise<void> {
    // We need the side to know which book to remove from
    // OrderService will pass this through in the full implementation
    this.store.removeBid("*", orderId)
    this.store.removeAsk("*", orderId)
  }

  async getOrder(providerOrderId: string): Promise<ProviderOrderResult> {
    return {
      providerOrderId,
      status: "open",
      filledQuantity: 0,
      averageFillPrice: null,
      trades: [],
      timestamp: new Date(),
    }
  }

  async getPositions(_accountId: string): Promise<ProviderPosition[]> {
    return []
  }

  async getAccountSummary(accountId: string): Promise<AccountSummary> {
    return {
      accountId,
      cashBalance: BigInt(0),
      currency: "XAF",
      buyingPower: BigInt(0),
    }
  }

  // Seeds initial depth on each instrument so there's
  // always liquidity available when the demo starts
  private seedOrderbook(): void {
    for (const [symbol, basePrice] of Object.entries(SEED_PRICES)) {
      // Seed 5 bid levels below base price
      for (let i = 1; i <= 5; i++) {
        const price = basePrice - BigInt(i) * BigInt(100)
        const qty = Math.floor(Math.random() * 50) + 10
        this.store.addBid(symbol, {
          orderId: uuidv4(),
          accountId: "seed",
          price,
          quantity: qty,
          remainingQuantity: qty,
          timestamp: Date.now(),
        })
      }

      // Seed 5 ask levels above base price
      for (let i = 1; i <= 5; i++) {
        const price = basePrice + BigInt(i) * BigInt(100)
        const qty = Math.floor(Math.random() * 50) + 10
        this.store.addAsk(symbol, {
          orderId: uuidv4(),
          accountId: "seed",
          price,
          quantity: qty,
          remainingQuantity: qty,
          timestamp: Date.now(),
        })
      }
    }
  }

  private assertKnownSymbol(symbol: string): void {
    if (!this.store.knownSymbols().includes(symbol)) {
      throw new EXSError(
        EXSErrorCode.INSTRUMENT_NOT_FOUND,
        `Instrument "${symbol}" not found in mock orderbook.`,
        { symbol },
        404,
      )
    }
  }

  shutdown(): void {
    this.simulator.stop()
  }
}