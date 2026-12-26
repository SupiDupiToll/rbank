import { getBalancesForUser } from "@/lib/banking";
import { prisma } from "@/lib/prisma";
import { refreshWalletPassForUser } from "@/lib/wallet/service";

export async function syncUserBalance(userId: string) {
  const [current, balances] = await Promise.all([
    prisma.user.findUnique({
      where: { id: userId },
      select: { balanceCents: true },
    }),
    getBalancesForUser(userId),
  ]);
  const balanceCents = balances.eurBalanceCents;

  if (current?.balanceCents === balanceCents) {
    return;
  }

  await prisma.user.update({
    where: { id: userId },
    data: { balanceCents },
  });
  await refreshWalletPassForUser(userId);
}

export async function syncAllUserBalances() {
  const users = await prisma.user.findMany({
    where: { role: "CUSTOMER" },
    select: { id: true },
  });
  for (const user of users) {
    await syncUserBalance(user.id);
  }
}
