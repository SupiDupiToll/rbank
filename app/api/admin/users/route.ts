import { NextResponse } from "next/server";
import { prisma } from "@/lib/prisma";
import { enforceRateLimit, requireAdmin, safeRoute } from "@/lib/api-helpers";
import { getBalancesFromTransactionGroups } from "@/lib/banking";
import { settleCustomerAccounting } from "@/lib/customer-accounting";
import { rateLimitPolicies } from "@/lib/rate-limit";

export async function GET(request: Request) {
  return safeRoute(async () => {
    const { error, user } = await requireAdmin();
    if (error || !user) return error;

    const rateLimitError = await enforceRateLimit(request, rateLimitPolicies.adminApi, user.id);
    if (rateLimitError) return rateLimitError;

    await settleCustomerAccounting();

    const [users, balanceGroups] = await Promise.all([
      prisma.user.findMany({
        where: { role: "CUSTOMER" },
        orderBy: { createdAt: "asc" },
        select: {
          id: true,
          customerId: true,
          displayName: true,
          stackUserId: true,
          balanceCents: true,
          isBlocked: true,
        }
      }),
      prisma.transaction.groupBy({
        by: ["userId", "currency", "type"],
        where: { user: { role: "CUSTOMER" } },
        _sum: { amount: true },
      }),
    ]);

    const balanceGroupsByUser = new Map<
      string,
      Array<{
        currency: "EUR" | "AIR";
        type: "INCOMING" | "OUTGOING";
        _sum: { amount: number | null };
      }>
    >();
    for (const group of balanceGroups) {
      const rows = balanceGroupsByUser.get(group.userId) ?? [];
      rows.push({
        currency: group.currency,
        type: group.type,
        _sum: group._sum,
      });
      balanceGroupsByUser.set(group.userId, rows);
    }

    return NextResponse.json({
      users: users.map((customer) => {
        const balances = getBalancesFromTransactionGroups(
          balanceGroupsByUser.get(customer.id) ?? [],
        );
        return {
          id: customer.id,
          customerId: customer.customerId,
          displayName: customer.displayName,
          stackUserId: customer.stackUserId,
          balanceCents: customer.balanceCents,
          computedBalanceCents: balances.eurBalanceCents,
          airBalance: balances.airBalance,
          isBlocked: customer.isBlocked,
        };
      })
    });
  });
}
