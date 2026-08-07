function required(key: string): string {
  const value = process.env[key]
  if (!value) throw new Error(`Missing required environment variable: ${key}`)
  return value
}

function optional(key: string, fallback: string): string {
  return process.env[key] ?? fallback
}

export const config = {
  app: {
    env: optional("NODE_ENV", "development"),
    port: parseInt(optional("PORT", "3000"), 10),
    logLevel: optional("LOG_LEVEL", "info"),
  },
  db: {
    url: required("DATABASE_URL"),
  },
  redis: {
    host: optional("REDIS_HOST", "localhost"),
    port: parseInt(optional("REDIS_PORT", "6379"), 10),
    password: optional("REDIS_PASSWORD", ""),
  },
  queue: {
    enabled: optional("QUEUE_ENABLED", "false") === "true",
  },
  jwt: {
    secret: required("JWT_SECRET"),
    expiry: optional("JWT_EXPIRY", "15m"),
    refreshExpiry: optional("JWT_REFRESH_EXPIRY", "7d"),
  },
  provider: {
    active: optional("ACTIVE_BROKER_PROVIDER", "mock") as "mock" | "manual" | "baas",
  },
} as const