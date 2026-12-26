import { Prisma } from "@/lib/generated/prisma/client";
import { prisma } from "@/lib/prisma";

const DAILY_OVERDRAFT_INTEREST_RATE = 0.03;
const DAY_MS = 24 * 60 * 60 * 1000;

function getUtcDayStart(date: Date) {
  return new Date(Date.UTC(date.getUTCFullYear(), date.getUTCMonth(), date.getUTCDate()));
}

function getUtcDayEnd(date: Date) {
  return new Date(getUtcDayStart(date).getTime() + DAY_MS - 1);
}

function addUtcDays(date: Date, days: number) {
  return new Date(date.getTime() + days * DAY_MS);
}

function getUtcDayKey(date: Date) {
  return getUtcDayStart(date).getTime();
}

export function calculateOverdraftInterestCents(balanceCents: number) {
  if (balanceCents >= 0) {
    return 0;
  }

  return Math.max(1, Math.round(Math.abs(balanceCents) * DAILY_OVERDRAFT_INTEREST_RATE));
}

async function settleOverdraftInterestForUser(userId: string) {
  const todayStart = getUtcDayStart(new Date());
  const lastDayToSettle = addUtcDays(todayStart, -1);

  const lastSettled = await prisma.transaction.findFirst({
    where: {
      userId,
      currency: "EUR",
      source: "OVERDRAFT_INTEREST",
      date: { lt: todayStart },
    },
    orderBy: { date: "desc" },
    select: { date: true },
  });
  const lastSettledDay = lastSettled ? getUtcDayStart(lastSettled.date) : null;

  if (lastSettledDay && lastSettledDay.getTime() >= lastDayToSettle.getTime()) {
    return;
  }

  // Ohne bisherige Dispozinsbuchung und ohne jemals negativen Kontostand gibt
  // es nichts abzurechnen. Die Prüfung läuft als einzelne SQL-Abfrage in der
  // Datenbank, statt die komplette Historie in den Worker zu laden.
  if (!lastSettledDay) {
    const negativeCheck = await prisma.$queryRaw<Array<{ hasNegative: boolean | null }>>`
      SELECT (COALESCE(MIN(running), 0) < 0) AS "hasNegative"
      FROM (
        SELECT SUM(CASE WHEN "type" = 'INCOMING' THEN "amount" ELSE -"amount" END)
          OVER (ORDER BY "date" ASC, "createdAt" ASC) AS running
        FROM "Transaction"
        WHERE "userId" = ${userId}
          AND "currency" = 'EUR'::"TransactionCurrency"
          AND "date" < ${todayStart.toISOString()}::timestamp
      ) AS balances
    `;

    if (!negativeCheck[0]?.hasNegative) {
      return;
    }
  }

  await prisma.$transaction(async (tx) => {
    const currentLastSettled = await tx.transaction.findFirst({
      where: {
        userId,
        currency: "EUR",
        source: "OVERDRAFT_INTEREST",
        date: { lt: todayStart },
      },
      orderBy: { date: "desc" },
      select: { date: true },
    });
    const currentLastSettledDay = currentLastSettled
      ? getUtcDayStart(currentLastSettled.date)
      : null;

    if (
      currentLastSettledDay &&
      currentLastSettledDay.getTime() >= lastDayToSettle.getTime()
    ) {
      return;
    }

    let startDay: Date;
    let balanceCents = 0;

    if (currentLastSettledDay) {
      startDay = addUtcDays(currentLastSettledDay, 1);

      const openingSums = await tx.transaction.groupBy({
        by: ["type"],
        where: {
          userId,
          currency: "EUR",
          date: { lt: startDay },
        },
        _sum: { amount: true },
      });
      balanceCents = openingSums.reduce(
        (sum, row) =>
          sum +
          (row.type === "INCOMING"
            ? (row._sum.amount ?? 0)
            : -(row._sum.amount ?? 0)),
        0,
      );
    } else {
      const firstTransaction = await tx.transaction.findFirst({
        where: { userId, currency: "EUR", date: { lt: todayStart } },
        orderBy: [{ date: "asc" }, { createdAt: "asc" }],
        select: { date: true },
      });

      if (!firstTransaction) {
        return;
      }

      startDay = getUtcDayStart(firstTransaction.date);
    }

    if (startDay.getTime() > lastDayToSettle.getTime()) {
      return;
    }

    const transactions = await tx.transaction.findMany({
      where: {
        userId,
        currency: "EUR",
        date: { gte: startDay, lt: todayStart },
      },
      orderBy: [{ date: "asc" }, { createdAt: "asc" }],
      select: {
        type: true,
        amount: true,
        date: true,
      },
    });

    let transactionIndex = 0;

    for (
      let currentDay = startDay;
      currentDay.getTime() <= lastDayToSettle.getTime();
      currentDay = addUtcDays(currentDay, 1)
    ) {
      const currentDayKey = currentDay.getTime();

      while (
        transactionIndex < transactions.length &&
        getUtcDayKey(transactions[transactionIndex].date) === currentDayKey
      ) {
        const transaction = transactions[transactionIndex];
        balanceCents +=
          transaction.type === "INCOMING" ? transaction.amount : -transaction.amount;
        transactionIndex += 1;
      }

      if (balanceCents >= 0) {
        continue;
      }

      const interestAmount = calculateOverdraftInterestCents(balanceCents);
      if (interestAmount <= 0) {
        continue;
      }

      await tx.transaction.create({
        data: {
          userId,
          type: "OUTGOING",
          amount: interestAmount,
          currency: "EUR",
          description: `Dispokreditzins ${currentDay.toISOString().slice(0, 10)}`,
          source: "OVERDRAFT_INTEREST",
          date: getUtcDayEnd(currentDay),
        },
      });

      balanceCents -= interestAmount;
    }
  }, { isolationLevel: Prisma.TransactionIsolationLevel.Serializable });
}

export async function settleOverdraftInterest(userId?: string) {
  if (userId) {
    await settleOverdraftInterestForUser(userId);
    return;
  }

  const customers = await prisma.user.findMany({
    where: { role: "CUSTOMER" },
    select: { id: true },
  });

  for (const customer of customers) {
    await settleOverdraftInterestForUser(customer.id);
  }
}
