import type { FastifyInstance } from "fastify"
import * as accountService from "./account.service"
import { requireAuth, resolveAccountId } from "@modules/auth/auth.guard"

export async function accountRoutes(app: FastifyInstance) {
  app.get("/accounts/me", { preHandler: requireAuth }, async (request) => {
    const accountId = resolveAccountId(request)
    return accountService.getMyAccount(accountId)
  })
}