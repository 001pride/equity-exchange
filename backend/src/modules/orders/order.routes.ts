import type { FastifyInstance, FastifyRequest } from "fastify"
import { orderService } from "./order.service"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"
import { requireAuth } from "@modules/auth/auth.guard"

// point of accountId resolution — reads from auth.guard 
import { resolveAccountId } from "@modules/auth/auth.guard"

export async function orderRoutes(app: FastifyInstance) {

  // ── POST /orders — place a new order ──────────────────────
  app.post("/orders", { preHandler: requireAuth }, async (request, reply) => {
    const body = request.body as any
    const accountId = resolveAccountId(request)

    if (!body.instrumentId || !body.symbol || !body.side || !body.type || !body.quantity) {
      throw new EXSError(
        EXSErrorCode.VALIDATION_ERROR,
        "Missing required fields: instrumentId, symbol, side, type, quantity.",
        {},
        400,
      )
    }

    if (!["BUY", "SELL"].includes(body.side)) {
      throw new EXSError(EXSErrorCode.VALIDATION_ERROR, "side must be BUY or SELL.", {}, 400)
    }

    if (!["MARKET", "LIMIT"].includes(body.type)) {
      throw new EXSError(EXSErrorCode.VALIDATION_ERROR, "type must be MARKET or LIMIT.", {}, 400)
    }

    const result = await orderService.placeOrder({
      accountId,
      instrumentId: body.instrumentId,
      symbol: body.symbol,
      side: body.side,
      type: body.type,
      quantity: Number(body.quantity),
      limitPrice: body.limitPrice ? BigInt(body.limitPrice) : undefined,
      idempotencyKey: body.idempotencyKey ?? crypto.randomUUID(),
    })

    return reply.status(202).send(result)
  })

  // ── GET /orders — list orders for the authenticated account ──
  app.get("/orders", { preHandler: requireAuth }, async (request, reply) => {
    const accountId = resolveAccountId(request)
    const query = request.query as any

    const orders = await orderService.listOrders(accountId, query.status)
    return reply.send(orders)
  })

  // ── GET /orders/:id — get a single order ──────────────────
  app.get("/orders/:id", { preHandler: requireAuth }, async (request, reply) => {
    const { id } = request.params as { id: string }
    const accountId = resolveAccountId(request)

    const order = await orderService.getOrder(id, accountId)
    return reply.send(order)
  })

  // ── DELETE /orders/:id — cancel an order ──────────────────
  app.delete("/orders/:id", { preHandler: requireAuth }, async (request, reply) => {
    const { id } = request.params as { id: string }
    const accountId = resolveAccountId(request)

    const result = await orderService.cancelOrder(id, accountId)
    return reply.send(result)
  })
}