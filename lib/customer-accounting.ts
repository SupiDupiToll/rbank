import { settleMaturedFestgeldAccounts } from "@/lib/festgeld";
import { settleOverdraftInterest } from "@/lib/overdraft";
import { processDuePayments } from "@/lib/loan";
import { syncUserBalance, syncAllUserBalances } from "@/lib/balance";

/**
 * Tagesgeschäft (Festgeld-Fälligkeit, Dispozinsen, Kreditraten) muss nicht bei
 * jeder Anfrage im selben Worker-Isolate neu laufen. Der Cache verhindert
 * wiederholte Lastspitzen; die eigentlichen Buchungen bleiben idempotent.
 */
const SETTLEMENT_INTERVAL_MS = 30_000;
const MAX_TRACKED_USERS = 5_000;
const lastSettlementAt = new Map<string, number>();

function shouldRunDailySettlement(userId: string) {
  const now = Date.now();
  const lastRun = lastSettlementAt.get(userId);

  if (lastRun !== undefined && now - lastRun < SETTLEMENT_INTERVAL_MS) {
    return false;
  }

  if (lastSettlementAt.size >= MAX_TRACKED_USERS) {
    for (const [key, timestamp] of lastSettlementAt) {
      if (now - timestamp >= SETTLEMENT_INTERVAL_MS) {
        lastSettlementAt.delete(key);
      }
    }
    if (lastSettlementAt.size >= MAX_TRACKED_USERS) {
      lastSettlementAt.clear();
    }
  }

  lastSettlementAt.set(userId, now);
  return true;
}

async function runDailySettlement(userId?: string) {
  await settleMaturedFestgeldAccounts(userId);
  await settleOverdraftInterest(userId);
  await processDuePayments(userId);
}

export async function settleCustomerAccounting(userId?: string) {
  if (userId) {
    if (shouldRunDailySettlement(userId)) {
      try {
        await runDailySettlement(userId);
      } catch (error) {
        lastSettlementAt.delete(userId);
        throw error;
      }
    }
    await syncUserBalance(userId);
    return;
  }

  await runDailySettlement();
  await syncAllUserBalances();
}
