import { unstable_rethrow } from "next/navigation";
import { adminApi, AdminApiError, getProfile } from "@/lib/api";
import type { Commerce, CommerceTab, Promotions } from "@/lib/commerce";
import { WalletPayments } from "@/components/commerce/wallet-payments";

export default async function CommercePage({
  searchParams,
}: {
  searchParams: Promise<{ tab?: string; published?: string }>;
}) {
  const search = await searchParams;
  let data: Commerce;
  try {
    data = await adminApi<Commerce>("/commerce");
  } catch (error) {
    unstable_rethrow(error);
    return (
      <section className="card console-panel">
        <h2>Wallet payments</h2>
        <p>
          {error instanceof AdminApiError && error.status === 403
            ? "This account does not have wallet administration access."
            : "Wallet administration is unavailable. Refresh to try again."}
        </p>
      </section>
    );
  }
  let promotions: Promotions | null = null;
  try {
    promotions = await adminApi<Promotions>("/commerce/promotions");
  } catch (error) {
    unstable_rethrow(error);
  }
  const admin = await getProfile();
  const tab = ["packs", "rates", "offers", "history"].includes(search.tab ?? "")
    ? (search.tab as CommerceTab)
    : "packs";
  return (
    <WalletPayments
      key={data.pricing.id}
      data={data}
      promotions={promotions}
      initialTab={tab}
      published={search.published}
      canOpenUsers={admin.capabilities.users_read}
    />
  );
}
