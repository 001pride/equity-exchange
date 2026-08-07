import { PrismaClient } from "@prisma/client"

// Single PrismaClient instance for the whole application.
// Instantiating multiple clients causes connection pool exhaustion.
const prisma = new PrismaClient({
  log: ["error", "warn"],
})

export default prisma