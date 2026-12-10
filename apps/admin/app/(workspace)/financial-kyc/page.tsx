import { authorizedApi } from "@/lib/api";
import {
  filteredQuery,
  type FinancialKycItem,
  type PageResult,
} from "@/lib/operations";
import { AccessIssue } from "@/components/access-issue";
import { FinancialKycQueue } from "@/components/financial-kyc-queue";

export const metadata = { title: "Financial KYC" };
export default async function FinancialKycPage({
  searchParams,
}: {
  searchParams: Promise<Record<string, string | undefined>>;
}) {
  const params = await searchParams;
  const query = filteredQuery(
    { ...params, status: params.status || "IN_REVIEW" },
    ["status", "q", "account_status", "from", "to", "cursor", "limit"],
  );
  try {
    return (
      <FinancialKycQueue
        initial={await authorizedApi<PageResult<FinancialKycItem>>(
          "kyc_review",
          `/payouts/kyc?${query}`,
        )}
        query={query}
      />
    );
  } catch (error) {
    return <AccessIssue error={error} />;
  }
}
