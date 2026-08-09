import type { FastifyInstance } from "fastify"
import * as authService from "./auth.service"
import { requireAuth } from "./auth.guard"
import { config } from "@config/index"
import { resolveUserId } from "./auth.guard"
import type {Language} from "@prisma/client"
import {EXSError,EXSErrorCode} from "@errors/errorTaxonomy"

export async function authRoutes(app: FastifyInstance) {
 app.post("/auth/register", async (request, reply) => {
  const { phoneNumber, password, email, firstName, lastName, dateOfBirth } = request.body as {
    phoneNumber: string
    password: string
    email?: string
    firstName: string
    lastName: string
    dateOfBirth: string
  }

  if (!firstName || !lastName || !dateOfBirth) {
    throw new EXSError(
      EXSErrorCode.VALIDATION_ERROR,
      "firstName, lastName, and dateOfBirth are required.",
      {},
      400,
    )
  }

  const { userId, accountId } = await authService.registerUser({
    phoneNumber, password, email, firstName, lastName, dateOfBirth,
  })
  const token = await reply.jwtSign({ userId, accountId }, { expiresIn: config.jwt.expiry })

  const refreshToken = await reply.jwtSign(
      { userId, accountId },
      { expiresIn: config.jwt.refreshExpiry },
    )

    return reply.status(201).send({ token, refreshToken, userId, accountId })
})

  app.post("/auth/login", async (request, reply) => {
    const { phoneNumber, password } = request.body as {
      phoneNumber: string
      password: string
    }

    const { userId, accountId } = await authService.verifyLogin({ phoneNumber, password })
    const token = await reply.jwtSign({ userId, accountId }, { expiresIn: config.jwt.expiry })

    const refreshToken = await reply.jwtSign(
      { userId, accountId },
      { expiresIn: config.jwt.refreshExpiry },
    )

    return reply.send({ token, refreshToken, userId, accountId })
  })

  app.post("/auth/refresh", async (request, reply) => {
    const { refreshToken } = request.body as { refreshToken: string }

    if (!refreshToken) {
      throw new EXSError(
        EXSErrorCode.UNAUTHORIZED,
        "Refresh token is required.",
        {},
        401,
      )
    }

    try {
      // Verify the refresh token using the same JWT secret
      const decoded = await request.jwtVerify({ onlyCookie: false }) as any

      // Issue a new access token
      const token = await reply.jwtSign(
        { userId: decoded.userId, accountId: decoded.accountId },
        { expiresIn: config.jwt.expiry },
      )

      // Issue a new refresh token (rolling refresh each use extends the session)
      const newRefreshToken = await reply.jwtSign(
        { userId: decoded.userId, accountId: decoded.accountId },
        { expiresIn: config.jwt.refreshExpiry },
      )

      return reply.send({ token, refreshToken: newRefreshToken })
    } catch (err) {
      throw new EXSError(
        EXSErrorCode.UNAUTHORIZED,
        "Invalid or expired refresh token.",
        {},
        401,
      )
    }
  })

  // Temporary — proves the guard works before we wire it into
  // portfolio/orders. Safe to remove once that's confirmed.
  app.get("/auth/me", { preHandler: requireAuth }, async (request) => {
    return request.user
  })

  app.patch("/auth/me/profile", { preHandler: requireAuth }, async (request) => {
    const userId = resolveUserId(request)
    const body = request.body as { preferredLanguage?: Language; email?: string }
    return authService.updateProfile(userId, body)
  })

  app.patch("/auth/me/phone", { preHandler: requireAuth }, async (request) => {
    const userId = resolveUserId(request)
    const { phoneNumber } = request.body as { phoneNumber: string }
    return authService.updatePhone(userId, phoneNumber)
  })

  app.patch("/auth/me/password", { preHandler: requireAuth }, async (request) => {
    const userId = resolveUserId(request)
    const body = request.body as { currentPassword: string; newPassword: string }
    return authService.changePassword(userId, body)
  })
}