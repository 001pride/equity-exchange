import type { Instrument } from "@prisma/client"
import type { Order } from "@prisma/client"

export interface ProviderCapabilities {
  name: string
  version: string
  supportsMarketOrders: boolean
  supportsLimitOrders: boolean
  supportsOrderbook: boolean
  supportsRealTimePrices: boolean
  supportsCancellation: boolean
  supportsPartialFills: boolean
  settlementDays: number
  tradingHours: {
    open: string
    close: string
    timezone: string
  } | null
}

export interface Quote {
  symbol: string
  bid: bigint
  ask: bigint
  lastPrice: bigint
  volume: number
  timestamp: Date
}

export interface OrderbookLevel {
  price: bigint
  quantity: number
  orderCount: number
}

export interface Orderbook {
  symbol: string
  bids: OrderbookLevel[]
  asks: OrderbookLevel[]
  timestamp: Date
}

export interface ProviderTrade {
  providerTradeId: string
  quantity: number
  price: bigint
  fee: bigint
  feeCurrency: string
  executedAt: Date
}

export interface ProviderOrderResult {
  providerOrderId: string
  status: "pending" | "open" | "filled" | "partially_filled" | "rejected"
  filledQuantity: number
  averageFillPrice: bigint | null
  trades: ProviderTrade[]
  timestamp: Date
}

export interface ProviderPosition {
  symbol: string
  quantity: number
  averageCost: bigint
}

export interface AccountSummary {
  accountId: string
  cashBalance: bigint
  currency: string
  buyingPower: bigint
}

export interface IBrokerProvider {
  getProviderInfo(): ProviderCapabilities
  healthCheck(): Promise<boolean>

  getInstruments(): Promise<Pick<Instrument, "symbol" | "name" | "exchange" | "currency" | "isin" | "sector" | "lotSize">[]>
  getQuote(symbol: string): Promise<Quote>
  getOrderbook(symbol: string): Promise<Orderbook>

  placeOrder(order: Order): Promise<ProviderOrderResult>
  cancelOrder(orderId: string, providerOrderId: string): Promise<void>
  getOrder(providerOrderId: string): Promise<ProviderOrderResult>

  getPositions(accountId: string): Promise<ProviderPosition[]>
  getAccountSummary(accountId: string): Promise<AccountSummary>
}