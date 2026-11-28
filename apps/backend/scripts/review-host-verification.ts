import { config } from "dotenv";
import { resolve } from "node:path";
import { Pool } from "pg";
import {
  backendRoot,
  loadEnvironment,
} from "../src/platform/config/environment.js";
import { MediaConfig } from "../src/modules/uploads/infrastructure/media-config.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import {
  reviewHostVerification,
  inspectHostVerification,
  previewVerificationRetention,
} from "../src/modules/verification/application/admin/host-review.js";
export {
  reviewHostVerification,
  inspectHostVerification,
  previewVerificationRetention,
};

if (process.argv[1]?.endsWith("/review-host-verification.js")) {
  config({ path: resolve(backendRoot, ".env"), quiet: true });
  const [command, id, reviewer, decision, reason, ...flags] =
    process.argv.slice(2);
  const url = process.env.MIGRATE_DATABASE_URL;
  if (!url) throw new Error("Missing MIGRATE_DATABASE_URL");
  const owner = new Pool({
    connectionString: url,
    max: 1,
    connectionTimeoutMillis: 1000,
  });
  try {
    const {
      rows: [role],
    } = await owner.query("SELECT current_user AS role");
    if (role.role !== "dilki_owner")
      throw new Error("Host review requires the migration role");
    if (command === "retention-preview") {
      console.log(
        JSON.stringify(await previewVerificationRetention(owner), null, 2),
      );
    } else if (command === "list") {
      const {
        rows: [role],
      } = await owner.query("SELECT current_user AS role");
      if (role.role !== "dilki_owner")
        throw new Error("Host review requires the migration role");
      const { rows } = await owner.query(
        "SELECT id,user_id,submitted_at,sla_due_at FROM host_verifications WHERE status='PENDING' ORDER BY submitted_at LIMIT 100",
      );
      console.log(JSON.stringify(rows, null, 2));
    } else if (command === "show" && id && reviewer) {
      const storage = new StorageProvider(new MediaConfig(loadEnvironment()));
      console.log(
        JSON.stringify(
          await inspectHostVerification(owner, storage, id, reviewer),
          null,
          2,
        ),
      );
    } else if (
      command === "decide" &&
      id &&
      reviewer &&
      ["APPROVED", "REJECTED"].includes(decision)
    ) {
      const result = await reviewHostVerification(
        owner,
        id,
        reviewer,
        decision as "APPROVED" | "REJECTED",
        reason === "--permanent" ? undefined : reason,
        reason === "--permanent" || flags.includes("--permanent"),
      );
      console.log(JSON.stringify({ id: result.id, status: result.status }));
    } else
      throw new Error(
        "Usage: host:review list | retention-preview | show <application-uuid> <reviewer> | decide <application-uuid> <reviewer> APPROVED|REJECTED [reason] [--permanent]",
      );
  } catch (error) {
    console.error(
      error instanceof Error ? error.message : "HOST_REVIEW_FAILED",
    );
    process.exitCode = 1;
  } finally {
    await owner.end();
  }
}
