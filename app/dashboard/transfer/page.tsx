import { CustomerTransferForm } from "@/components/customer-transfer-form";
import { getBalancesForUser } from "@/lib/banking";
import { CACHE_TTL, pageCacheKeys, remember } from "@/lib/cache";
import { settleCustomerAccounting } from "@/lib/customer-accounting";
import { getCurrentAppUser } from "@/lib/current-user";

export default async function TransferPage() {
  const user = await getCurrentAppUser();

  if (!user) {
    return null;
  }

  const balances = await remember(
    pageCacheKeys.transfer(user.id),
    CACHE_TTL.page,
    async () => {
      await settleCustomerAccounting(user.id);
      return getBalancesForUser(user.id);
    },
  );

  return (
    <div className="space-y-4 pb-8">
      <CustomerTransferForm
        airBalance={balances.airBalance}
        balanceCents={balances.eurBalanceCents}
      />
    </div>
  );
}
