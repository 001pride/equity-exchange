import { Queue } from "bullmq"
import { config } from "@config/index"

export const redisConnection = {
  host: config.redis.host,
  port: config.redis.port,
  password: config.redis.password || undefined,
  maxRetriesPerRequest: null,
  enableReadyCheck: false,
  enableOfflineQueue: true,
  connectTimeout: 10000,
  disconnectTimeout: 2000,
  commandTimeout: 5000,
  retryStrategy(times: number) {
    if (times > 20) return null
    return Math.min(times * 200, 2000)
  },
  reconnectOnError(err: Error) {
    const targetErrors = ["READONLY", "ECONNRESET", "ETIMEDOUT"]
    return targetErrors.some(e => err.message.includes(e))
  },
  socket: {
    keepAlive: 10000,
    noDelay: true,
    reconnectStrategy: (retries: number) => Math.min(retries * 100, 3000),
  },
}

export interface OrderJobPayload {
  orderId: string
  accountId: string
  instrumentId: string
  symbol: string
}

export const orderQueue = new Queue<OrderJobPayload>("orders", {
  connection: redisConnection,
  defaultJobOptions: {
    attempts: 3,
    backoff: {
      type: "exponential",
      delay: 1000,
    },
    removeOnComplete: 100,
    removeOnFail: 200,
  },
})