import type { FastifyInstance } from "fastify"
import * as instrumentService from "./instrument.service"
import { providerRegistry } from "@providers/ProviderRegistry"
import { EXSError, EXSErrorCode, HTTP_STATUS } from "@errors/errorTaxonomy"

export async function instrumentRoutes(app: FastifyInstance) {
  // ── GET /instruments ───────────────────────────────────
  app.get("/instruments", async () => {
    return instrumentService.listInstruments()
  })

  // ── GET /instruments/:symbol ───────────────────────────
  app.get("/instruments/:symbol", async (request) => {
    const { symbol } = request.params as { symbol: string }
    return instrumentService.getInstrumentBySymbol(symbol)
  })

  // ── GET /instruments/:symbol/quote ─────────────────────
  app.get("/instruments/:symbol/quote", async (request, reply) => {
    const { symbol } = request.params as { symbol: string }

    // Verify instrument exists in DB first
    await instrumentService.getInstrumentBySymbol(symbol)

    const capabilities = providerRegistry.getActiveCapabilities()
    if (!capabilities.supportsRealTimePrices) {
      throw new EXSError(
        EXSErrorCode.PROVIDER_NOT_SUPPORTED,
        "Active provider does not support real-time quotes.",
        { provider: capabilities.name },
        HTTP_STATUS[EXSErrorCode.PROVIDER_NOT_SUPPORTED],
      )
    }

    const quote = await providerRegistry.getProvider().getQuote(symbol.toUpperCase())

    return reply.send({
      symbol: quote.symbol,
      bid: quote.bid.toString(),
      ask: quote.ask.toString(),
      lastPrice: quote.lastPrice.toString(),
      volume: quote.volume,
      timestamp: quote.timestamp,
    })
  })

  // ── GET /instruments/:symbol/orderbook ─────────────────
  app.get("/instruments/:symbol/orderbook", async (request, reply) => {
    const { symbol } = request.params as { symbol: string }

    await instrumentService.getInstrumentBySymbol(symbol)

    const capabilities = providerRegistry.getActiveCapabilities()
    if (!capabilities.supportsOrderbook) {
      throw new EXSError(
        EXSErrorCode.PROVIDER_NOT_SUPPORTED,
        "Active provider does not support orderbook data.",
        { provider: capabilities.name },
        HTTP_STATUS[EXSErrorCode.PROVIDER_NOT_SUPPORTED],
      )
    }

    const orderbook = await providerRegistry.getProvider().getOrderbook(symbol.toUpperCase())

    return reply.send({
      symbol: orderbook.symbol,
      bids: orderbook.bids.map(b => ({
        price: b.price.toString(),
        quantity: b.quantity,
        orderCount: b.orderCount,
      })),
      asks: orderbook.asks.map(a => ({
        price: a.price.toString(),
        quantity: a.quantity,
        orderCount: a.orderCount,
      })),
      timestamp: orderbook.timestamp,
    })
  })
}