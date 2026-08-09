import type { FastifyInstance } from "fastify"
import * as walletService from "./wallet.service"
import { requireAuth } from "@modules/auth/auth.guard"
import { resolveAccountId } from "@modules/auth/auth.guard"
import { EXSError, EXSErrorCode } from "@errors/errorTaxonomy"

export async function walletRoutes(app: FastifyInstance) {

  // ── GET /wallets 
  app.get("/wallets", { preHandler: requireAuth }, async (request, reply) => {
    const accountId = resolveAccountId(request)
    const wallets = await walletService.getWallets(accountId)
    return reply.send(wallets)
  })

  // ── GET /wallets/transactions 
  app.get("/wallets/transactions", { preHandler: requireAuth }, async (request, reply) => {
    const accountId = resolveAccountId(request)
    const query = request.query as { limit?: string }
    const limit = query.limit ? parseInt(query.limit) : 50
    const transactions = await walletService.getTransactions(accountId, limit)
    return reply.send(transactions)
  })

  // ── POST /wallets/deposit/mock 
  app.post("/wallets/deposit/mock", { preHandler: requireAuth }, async (request, reply) => {
    const accountId = resolveAccountId(request)
    const { amount, currency } = request.body as {
      amount: number
      currency?: "XAF" | "XOF" | "NGN" | "GHS"
    }

    if (!amount) {
      throw new EXSError(
        EXSErrorCode.VALIDATION_ERROR,
        "amount is required.",
        {},
        400,
      )
    }

    const result = await walletService.mockDeposit(accountId, amount, currency ?? "XAF")
    return reply.status(201).send(result)
  })

  // ── POST /wallets/withdraw 
  app.post("/wallets/withdraw", { preHandler: requireAuth }, async (request, reply) => {
    const accountId = resolveAccountId(request)
    const { amount, currency } = request.body as {
      amount: number
      currency?: "XAF" | "XOF" | "NGN" | "GHS"
    }

    if (!amount) {
      throw new EXSError(
        EXSErrorCode.VALIDATION_ERROR,
        "amount is required.",
        {},
        400,
      )
    }

    const result = await walletService.mockWithdraw(accountId, amount, currency ?? "XAF")
    return reply.send(result)
  })
}