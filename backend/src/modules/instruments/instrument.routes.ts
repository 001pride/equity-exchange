import type { FastifyInstance } from "fastify"
import * as instrumentService from "./instrument.service"


export async function instrumentRoutes(app: FastifyInstance) {
  app.get("/instruments", async () => {
    return instrumentService.listInstruments()
  })

  app.get("/instruments/:symbol", async (request) => {
    const { symbol } = request.params as { symbol: string }
    return instrumentService.getInstrumentBySymbol(symbol)
  })

}

