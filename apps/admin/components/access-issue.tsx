import Link from "next/link";
import { unstable_rethrow } from "next/navigation";
import { AdminApiError } from "@/lib/api";

export function AccessIssue({ error }: { error: unknown }) {
  unstable_rethrow(error);
  if (!(error instanceof AdminApiError)) throw error;
  return (
    <section className="card console-panel" role="alert">
      <h2>
        {error.status === 403
          ? "Access required"
          : error.status === 404
            ? "Record not found"
            : "Workspace unavailable"}
      </h2>
      <p>
        {error.status === 403
          ? "Your account does not have permission to view this section. Contact the workspace owner."
          : error.status === 404
            ? "This record is unavailable or no longer exists."
            : "The service did not confirm this request. Please try again after it recovers."}
      </p>
      <Link href="/" className="text-link">
        Back to overview
      </Link>
    </section>
  );
}
