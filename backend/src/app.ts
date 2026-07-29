import "dotenv/config"
import Fastify from "fastify"
import fastifyCors from "@fastify/cors"
import fastifyJwt from "@fastify/jwt"
import fastifyWebsocket from "@fastify/websocket"

import { config } from "@config/index"
import { providerRegistry } from "@providers/ProviderRegistry"
import { MockAdapter } from "@providers/mock/MockAdapter"
import { ManualBrokerAdapter } from "@providers/manual/ManualBrokerAdapter"
import { EXSError } from "@errors/errorTaxonomy"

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

  //  Plugins
  await app.register(fastifyCors, { origin: true })
  await app.register(fastifyJwt, { secret: config.jwt.secret })
  await app.register(fastifyWebsocket)

  //  Register providers
  providerRegistry.register("mock", new MockAdapter())
  providerRegistry.register("manual", new ManualBrokerAdapter())
  providerRegistry.setActive(config.provider.active)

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

  //  Provider capabilities 
  app.get("/provider/capabilities", async () => {
    return providerRegistry.getActiveCapabilities()
  })

  //  Global error handler 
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

  // Start
  try {
    await app.listen({ port: config.app.port, host: "0.0.0.0" })
  } catch (err) {
    app.log.error(err)
    process.exit(1)
  }
}

main()