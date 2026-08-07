import prisma from "@db/index"

export function findAllActive() {
  return prisma.instrument.findMany({
    where: { isActive: true },
    orderBy: { symbol: "asc" },
  })
}

export function findBySymbol(symbol: string) {
  return prisma.instrument.findUnique({
    where: { symbol },
  })
}