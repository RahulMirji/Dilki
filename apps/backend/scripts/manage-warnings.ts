import { config } from "dotenv";
import { resolve } from "node:path";
import { Pool } from "pg";
import { backendRoot } from "../src/platform/config/environment.js";
import { ApiError } from "../src/platform/http/api-exception.filter.js";
import {
  issueWarning,
  reverseWarning,
} from "../src/modules/safety/application/admin/warnings.js";
export { issueWarning, reverseWarning };

async function main() {
  config({ path: resolve(backendRoot, ".env"), quiet: true });
  let owner: Pool | undefined;
  try {
    const url = process.env.MIGRATE_DATABASE_URL;
    if (!url) throw new ApiError("WARNING_DATABASE_UNAVAILABLE", 503);
    owner = new Pool({
      connectionString: url,
      max: 1,
      connectionTimeoutMillis: 1000,
    });
    const {
      rows: [role],
    } = await owner.query<{ role: string }>("SELECT current_user AS role");
    if (role?.role !== "dilki_owner")
      throw new ApiError("ADMIN_ROLE_REQUIRED", 403);
    const args = process.argv.slice(2);
    let result;
    if (args[0] === "warn" && args.length === 8) {
      const [
        ,
        accountId,
        callId,
        violation,
        expiresAt,
        actor,
        operationId,
        reason,
      ] = args;
      result = await issueWarning(owner, {
        accountId,
        callId,
        violation,
        expiresAt,
        actor,
        operationId,
        reason,
      });
    } else if (args[0] === "reverse" && args.length === 4) {
      const [, strikeId, actor, reason] = args;
      result = await reverseWarning(owner, { strikeId, actor, reason });
    } else {
      console.error(
        "Usage: manage-warnings warn <account-uuid> <call-uuid> <violation> <expires-ISO> <actor> <operation-uuid> <reason> | reverse <strike-uuid> <actor> <reason>",
      );
      process.exitCode = 1;
      return;
    }
    console.log(
      JSON.stringify({
        id: result.id,
        level: result.level,
        reversed: result.reversed_at !== null,
      }),
    );
  } catch (error) {
    // Database/provider errors can contain credentials or personal data; emit only known typed codes.
    console.error(
      error instanceof ApiError ? error.code : "WARNING_OPERATION_FAILED",
    );
    process.exitCode = 1;
  } finally {
    await owner?.end();
  }
}

if (process.argv[1]?.endsWith("/manage-warnings.js")) void main();
