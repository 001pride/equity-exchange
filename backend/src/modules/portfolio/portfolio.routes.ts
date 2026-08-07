import type { FastifyInstance, FastifyRequest } from "fastify"
import * as portfolioService from "@modules/portfolio/portfolio.service"
import { requireAuth } from "@modules/auth/auth.guard"

// point of accountId resolution which reads from the verified
import {resolveAccountId } from "@modules/auth/auth.guard"

export async function portfolioRoutes(app: FastifyInstance) {
  app.get("/portfolio/positions", { preHandler: requireAuth }, async (request) => {
    const accountId = resolveAccountId(request)
    return portfolioService.getPositions(accountId)
  })

  app.get("/portfolio/transactions", { preHandler: requireAuth }, async (request) => {
    const accountId = resolveAccountId(request)
    return portfolioService.getTransactions(accountId)
  })
}