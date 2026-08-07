import prisma from "@db/index"

export function findAccountWithWallets(accountId: string) {
  return prisma.account.findUnique({
    where: { id: accountId },
    include: { wallets: true },
  })
}