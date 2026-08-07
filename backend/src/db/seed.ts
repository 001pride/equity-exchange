import { PrismaClient } from "@prisma/client"
import { v4 as uuidv4 } from "uuid"

const prisma = new PrismaClient()

async function main() {
  console.log("🌱 Seeding EXS database...")

  // ── Instruments ───────────────────────────────────────────
  const instruments = [
    {
      id: uuidv4(),
      symbol: "SNI",
      name: "Société Nationale d'Investissement",
      exchange: "BVMAC",
      currency: "XAF" as const,
      isin: "CM0000000001",
      sector: "Finance",
      isActive: true,
      lotSize: 1,
    },
    {
      id: uuidv4(),
      symbol: "SEMC",
      name: "Société des Eaux Minérales du Cameroun",
      exchange: "BVMAC",
      currency: "XAF" as const,
      isin: "CM0000000002",
      sector: "Consumer Goods",
      isActive: true,
      lotSize: 1,
    },
    {
      id: uuidv4(),
      symbol: "SAFACAM",
      name: "Société Africaine Forestière et Agricole du Cameroun",
      exchange: "BVMAC",
      currency: "XAF" as const,
      isin: "CM0000000003",
      sector: "Agriculture",
      isActive: true,
      lotSize: 1,
    },
    {
      id: uuidv4(),
      symbol: "SOCAPALM",
      name: "Société Camerounaise de Palmeraies",
      exchange: "BVMAC",
      currency: "XAF" as const,
      isin: "CM0000000004",
      sector: "Agriculture",
      isActive: true,
      lotSize: 1,
    },
    {
      id: uuidv4(),
      symbol: "NDLC",
      name: "Ndlc Finance",
      exchange: "BVMAC",
      currency: "XAF" as const,
      isin: "CM0000000005",
      sector: "Finance",
      isActive: true,
      lotSize: 1,
    },
  ]

  for (const instrument of instruments) {
    await prisma.instrument.upsert({
      where: { symbol: instrument.symbol },
      update: {},
      create: instrument,
    })
  }
  console.log(`✅ ${instruments.length} instruments seeded`)

  // ── Demo user ─────────────────────────────────────────────
  const userId = uuidv4()
  const user = await prisma.user.upsert({
    where: { phoneNumber: "+237600000001" },
    update: {},
    create: {
      id: userId,
      phoneNumber: "+237600000001",
      email: "demo@exs.cm",
      passwordHash: "demo_hash_not_for_production",
      preferredLanguage: "FR",
      status: "ACTIVE",
    },
  })
  console.log(`✅ Demo user seeded: ${user.id}`)

  // ── Demo account ──────────────────────────────────────────
  const accountId = uuidv4()
  const account = await prisma.account.upsert({
    where: { accountNumber: "EXS-DEMO-001" },
    update: {},
    create: {
      id: accountId,
      userId: user.id,
      accountNumber: "EXS-DEMO-001",
      type: "INDIVIDUAL",
      status: "ACTIVE",
      baseCurrency: "XAF",
    },
  })
  console.log(`✅ Demo account seeded: ${account.id}`)

  // ── Demo wallet — funded with 5,000,000 XAF ───────────────
  const wallet = await prisma.wallet.upsert({
    where: {
      accountId_currency: {
        accountId: account.id,
        currency: "XAF",
      },
    },
    update: {},
    create: {
      accountId: account.id,
      currency: "XAF",
      availableBalance: BigInt(5_000_000),
      reservedBalance: BigInt(0),
    },
  })
  console.log(`✅ Demo wallet seeded: 5,000,000 XAF (id: ${wallet.id})`)

  // ── Deposit transaction record ────────────────────────────
  await prisma.transaction.create({
    data: {
      walletId: wallet.id,
      type: "DEPOSIT",
      amount: BigInt(5_000_000),
      currency: "XAF",
      status: "COMPLETED",
      reference: "SEED-DEPOSIT-001",
      provider: "seed",
    },
  })
  console.log(`✅ Seed deposit transaction written`)

  // ── Print demo credentials ────────────────────────────────
  console.log("\n── Demo Credentials ─────────────────────────")
  console.log(`Account ID : ${account.id}`)
  console.log(`Wallet     : 5,000,000 XAF`)
  console.log(`Phone      : +237600000001`)
  console.log("─────────────────────────────────────────────\n")
}

main()
  .catch((e) => {
    console.error("Seed failed:", e)
    process.exit(1)
  })
  .finally(async () => {
    await prisma.$disconnect()
  })