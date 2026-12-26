import { randomInt } from "node:crypto";
import { Prisma, TransactionCurrency } from "@/lib/generated/prisma/client";
import { prisma } from "@/lib/prisma";

export function calculateBalanceCents(
  transactions: Array<{
    type: "INCOMING" | "OUTGOING";
    amount: number;
    currency?: TransactionCurrency;
  }>,
  currency: TransactionCurrency = "EUR",
) {
  return transactions.reduce((sum, transaction) => {
    if ((transaction.currency ?? "EUR") !== currency) {
      return sum;
    }

    return sum + (transaction.type === "INCOMING" ? transaction.amount : -transaction.amount);
  }, 0);
}

export type TransactionBalanceGroup = {
  currency: TransactionCurrency;
  type: "INCOMING" | "OUTGOING";
  _sum: { amount: number | null };
};

type TransactionGroupByClient = Pick<Prisma.TransactionClient, "transaction">;

type TransactionGroupByQuery = (args: {
  by: ["currency", "type"];
  where: { userId: string };
  _sum: { amount: true };
}) => Promise<TransactionBalanceGroup[]>;

/**
 * Summiert Kontostände direkt in der Datenbank (groupBy), statt alle
 * Transaktionen in den Worker zu laden und dort zu addieren.
 */
export async function getBalancesForUser(
  userId: string,
  client: TransactionGroupByClient = prisma,
) {
  const groupBy = client.transaction.groupBy as unknown as TransactionGroupByQuery;
  const rows = await groupBy({
    by: ["currency", "type"],
    where: { userId },
    _sum: { amount: true },
  });

  return getBalancesFromTransactionGroups(rows);
}

export function getBalancesFromTransactionGroups(rows: TransactionBalanceGroup[]) {
  let eurBalanceCents = 0;
  let airBalance = 0;

  for (const row of rows) {
    const amount = row._sum.amount ?? 0;
    const signedAmount = row.type === "INCOMING" ? amount : -amount;

    if (row.currency === "EUR") {
      eurBalanceCents += signedAmount;
    } else if (row.currency === "AIR") {
      airBalance += signedAmount;
    }
  }

  return { eurBalanceCents, airBalance };
}

export async function getUserBalanceCents(
  userId: string,
  currency: TransactionCurrency = "EUR",
) {
  if (currency === "EUR") {
    const user = await prisma.user.findUnique({
      where: { id: userId },
      select: { balanceCents: true },
    });
    return user?.balanceCents ?? 0;
  }

  const rows = await prisma.transaction.groupBy({
    by: ["type"],
    where: { userId, currency },
    _sum: { amount: true },
  });

  return rows.reduce(
    (sum, row) => sum + (row.type === "INCOMING" ? (row._sum.amount ?? 0) : -(row._sum.amount ?? 0)),
    0,
  );
}

export function getBalancesByCurrency(
  transactions: Array<{
    type: "INCOMING" | "OUTGOING";
    amount: number;
    currency?: TransactionCurrency;
  }>,
) {
  return {
    eurBalanceCents: calculateBalanceCents(transactions, "EUR"),
    airBalance: calculateBalanceCents(transactions, "AIR"),
  };
}

export function generateCustomerId() {
  return randomInt(10_000_000, 100_000_000).toString();
}
