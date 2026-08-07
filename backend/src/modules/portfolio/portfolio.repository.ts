import prisma from "@db/index"

export function findPositionsByAccountId(accountId: string) {
  return prisma.position.findMany({
    where: { accountId },
    include: {
      instrument: {
        select: { symbol: true, name: true },
      },
    },
    orderBy: { updatedAt: "desc" },
  })
}

export function findTransactionsByAccountId(accountId: string) {
  return prisma.transaction.findMany({
    where: { wallet: { accountId } },
    orderBy: { createdAt: "desc" },
  })
}