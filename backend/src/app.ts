import "dotenv/config"
import Fastify from "fastify"
import fastifyCors from "@fastify/cors"
import fastifyJwt from "@fastify/jwt"
import fastifyWebsocket from "@fastify/websocket"

// BigInt JSON serialization polyfill
;(BigInt.prototype as any).toJSON = function () {
  return this.toString()
}

import { config } from "@config/index"
import { providerRegistry } from "@providers/ProviderRegistry"
import { MockAdapter } from "@providers/mock/MockAdapter"
import { ManualBrokerAdapter } from "@providers/manual/ManualBrokerAdapter"
import { EXSError } from "@errors/errorTaxonomy"
import { startOrderWorker } from "@queue/worker"
import { orderRoutes } from "@modules/orders/order.routes"
import { instrumentRoutes } from "@modules/instruments/instrument.routes"
import { portfolioRoutes } from "@modules/portfolio/portfolio.routes"
import { authRoutes } from "@modules/auth/auth.routes"
import { accountRoutes } from "@modules/accounts/account.routes"
import { walletRoutes } from "@modules/wallets/wallet.routes"

async function main() {
  const app = Fastify({
    logger: {
      level: config.app.logLevel,
      transport:
        config.app.env === "development"
          ? { target: "pino-pretty" }
          : undefined,
    },
  })

  // global error handler

   app.setErrorHandler((error, _request, reply) => {
    if (error instanceof EXSError) {
      return reply.status(error.httpStatus).send(error.toJSON())
    }
    app.log.error(error)
    return reply.status(500).send({
      error: {
        code: "UNKNOWN",
        message: "An unexpected error occurred.",
      },
    })
  })

  //  Plugins
  await app.register(fastifyCors, { origin: true })
  await app.register(fastifyJwt, { secret: config.jwt.secret })
  await app.register(fastifyWebsocket)
  await app.register(orderRoutes)
  await app.register(instrumentRoutes)
  await app.register(portfolioRoutes)
  await app.register(authRoutes)
  await app.register(accountRoutes)
  await app.register(walletRoutes)

  //  Register providers
  providerRegistry.register("mock", new MockAdapter())
  providerRegistry.register("manual", new ManualBrokerAdapter())
  providerRegistry.setActive(config.provider.active)
  
  if (config.queue.enabled) {
    startOrderWorker()
    app.log.info("Order worker started")
  } else {
    app.log.info("Order worker disabled (QUEUE_ENABLED=false) — orders process directly")
  }

  app.log.info(`Active provider: ${config.provider.active}`)

  //  Health check 
  app.get("/health", async () => {
    const providerHealthy = await providerRegistry.getProvider().healthCheck()
    return {
      status: "ok",
      provider: config.provider.active,
      providerHealthy,
      timestamp: new Date().toISOString(),
    }
  })

  app.get("/test-error", async () => {
    throw new Error("plain test error")
  })

  //  Provider capabilities 
  app.get("/provider/capabilities", async () => {
    return providerRegistry.getActiveCapabilities()
  }) 
  

  // Start
  try {
    await app.listen({ port: config.app.port, host: "0.0.0.0" })
  } catch (err) {
    app.log.error(err)
    process.exit(1)
  }
}

main()