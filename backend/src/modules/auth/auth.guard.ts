import type { FastifyRequest, FastifyReply } from "fastify"
import { EXSError, EXSErrorCode, HTTP_STATUS } from "@errors/errorTaxonomy"


export async function requireAuth(request: FastifyRequest, _reply: FastifyReply) {
  try {
    await request.jwtVerify()
  } catch {
    throw new EXSError(
      EXSErrorCode.UNAUTHORIZED,
      "Missing or invalid authentication token.",
      {},
      HTTP_STATUS[EXSErrorCode.UNAUTHORIZED],
    )
  }
}

export function resolveAccountId(request: FastifyRequest): string {
  return (request.user as { accountId: string }).accountId
}

export function resolveUserId(request: FastifyRequest): string {
  return (request.user as { userId: string }).userId
}