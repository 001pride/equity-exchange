import type {
  IBrokerProvider,
  ProviderCapabilities,
  Quote,
  Orderbook,
  ProviderOrderResult,
  ProviderPosition,
  AccountSummary,
} from "../IBrokerProvider"
import type { Order, Instrument } from "@prisma/client"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"

export class ManualBrokerAdapter implements IBrokerProvider {

  getProviderInfo(): ProviderCapabilities {
    return {
      name: "manual",
      version: "1.0.0",
      supportsMarketOrders: false,
      supportsLimitOrders: true,
      supportsOrderbook: false,
      supportsRealTimePrices: false,
      supportsCancellation: true,
      supportsPartialFills: false,
      settlementDays: 3,
      tradingHours: {
        open: "08:00",
        close: "15:00",
        timezone: "Africa/Douala",
      },
    }
  }

  async healthCheck(): Promise<boolean> {
    return true
  }

  async getInstruments(): Promise<Pick<Instrument, "symbol" | "name" | "exchange" | "currency" | "isin" | "sector" | "lotSize">[]> {
    return []
  }

  async getQuote(_symbol: string): Promise<Quote> {
    throw new EXSError(
      EXSErrorCode.PROVIDER_NOT_SUPPORTED,
      "Manual adapter does not support real-time quotes.",
      {},
      501,
    )
  }

  async getOrderbook(_symbol: string): Promise<Orderbook> {
    throw new EXSError(
      EXSErrorCode.PROVIDER_NOT_SUPPORTED,
      "Manual adapter does not support orderbook data.",
      {},
      501,
    )
  }

  async placeOrder(order: Order): Promise<ProviderOrderResult> {
    // In the real manual flow, this writes to a pending queue
    // and waits for ops team confirmation via the ops dashboard.
    // For now, returns pending status immediately.
    return {
      providerOrderId: `manual-${order.id}`,
      status: "pending",
      filledQuantity: 0,
      averageFillPrice: null,
      trades: [],
      timestamp: new Date(),
    }
  }

  async cancelOrder(_orderId: string, _providerOrderId: string): Promise<void> {
    // Ops team cancels manually — no-op for now
    return
  }

  async getOrder(providerOrderId: string): Promise<ProviderOrderResult> {
    return {
      providerOrderId,
      status: "pending",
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
}