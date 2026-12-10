import { config } from "dotenv";
import { randomUUID } from "node:crypto";
import { resolve } from "node:path";
import { createInterface } from "node:readline/promises";
import { Writable } from "node:stream";
import { Pool } from "pg";
import { isEmail } from "class-validator";
import { backendRoot } from "../src/platform/config/environment.js";
import { hashAdminPassword } from "../src/modules/admin-access/domain/admin-password.js";

export async function grantAdminDatabase(owner: Pool, roleName: string) {
  if (!/^dilki_admin(?:_[a-z0-9_]+)?$/.test(roleName))
    throw new Error("Use a dedicated dilki_admin PostgreSQL login.");
  const role = `"${roleName}"`;
  const client = await owner.connect();
  try {
    await client.query("BEGIN");
    const {
      rows: [database],
    } = await client.query("SELECT current_database() AS name");
    const databaseName = '"' + database.name.replaceAll('"', '""') + '"';
    await client.query(`GRANT CONNECT ON DATABASE ${databaseName} TO ${role};
      GRANT USAGE ON SCHEMA public TO ${role};
      GRANT SELECT ON admins,admin_sessions,admin_auth_events,host_verifications,host_verification_challenges,host_verification_events TO ${role};
      GRANT SELECT(id,public_id,nickname,status,role) ON users TO ${role};
      GRANT SELECT ON media_assets,account_strikes TO ${role};
      GRANT INSERT ON admin_sessions,admin_auth_events,host_verification_events TO ${role};
      GRANT UPDATE(revoked_at) ON admin_sessions TO ${role};
      GRANT UPDATE(status,reason_code,permanent,reviewer_id,decided_at) ON host_verifications TO ${role};
      GRANT EXECUTE ON FUNCTION lock_host_for_review(uuid) TO ${role};
      GRANT SELECT ON wallet_promotion_campaigns,wallet_promotion_grants,wallet_spin_attempts,wallet_recharge_quotes,wallet_pricing_versions,wallet_bundles,wallet_purchase_orders,wallet_payment_attempts,ledger_accounts,ledger_journals,ledger_lines,commercial_audit_events TO ${role};
      GRANT INSERT ON wallet_promotion_campaigns,wallet_pricing_versions,wallet_bundles,commercial_audit_events TO ${role};
      GRANT UPDATE(active) ON wallet_pricing_versions TO ${role};
      GRANT UPDATE(active,paused) ON wallet_promotion_campaigns TO ${role};
      DROP POLICY IF EXISTS ${role} ON media_assets;
      CREATE POLICY ${role} ON media_assets FOR SELECT TO ${role} USING(purpose IN('HOST_VERIFICATION_VIDEO','KYC_DOCUMENT'));
      GRANT SELECT,UPDATE ON host_financial_kyc,host_payout_methods TO ${role};
      GRANT SELECT ON host_kyc_documents,host_withdrawals,host_withdrawal_holds,payout_policy_versions,payout_webhook_events,payout_simulated_objects TO ${role};
      GRANT SELECT,INSERT ON payout_audit_events TO ${role};
      GRANT EXECUTE ON FUNCTION lock_payout_review_account(uuid) TO ${role};
      GRANT EXECUTE ON FUNCTION emit_payout_kyc_review_notice(uuid,integer) TO ${role};`);
    await client.query(`
      GRANT EXECUTE ON FUNCTION admin_users_read(uuid,text,text,jsonb) TO ${role};
      GRANT EXECUTE ON FUNCTION admin_users_action(uuid,text,uuid,jsonb) TO ${role};
      GRANT EXECUTE ON FUNCTION admin_users_warning(uuid,text,uuid,jsonb) TO ${role};
      GRANT SELECT,INSERT,UPDATE ON payout_reconcile_operations TO ${role};`);
    await client.query("COMMIT");
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}

/** Owner-only account maintenance. Passwords are read from hidden stdin, never argv or logs. */
export async function saveAdmin(
  owner: Pool,
  email: string,
  name: string,
  password: string,
  avatar: string | null = null,
) {
  email = email.trim().toLowerCase();
  if (
    !isEmail(email) ||
    email.length > 254 ||
    !name.trim() ||
    name.trim().length > 80 ||
    password.length < 15 ||
    password.length > 256
  )
    throw new Error(
      "Use a valid email, a 1–80 character name, and a 15–256 character password.",
    );
  if (
    avatar &&
    (new URL(avatar).protocol !== "https:" ||
      new URL(avatar).username ||
      new URL(avatar).password)
  )
    throw new Error("The optional avatar must be an HTTPS image URL.");
  const passwordHash = await hashAdminPassword(password);
  const client = await owner.connect();
  try {
    await client.query("BEGIN");
    const {
      rows: [admin],
    } = await client.query(
      `INSERT INTO admins(id,email,name,password_hash,avatar_url)
      VALUES($1,$2,$3,$4,$5) ON CONFLICT(email) DO UPDATE SET name=EXCLUDED.name,
      password_hash=EXCLUDED.password_hash,avatar_url=EXCLUDED.avatar_url,active=true,auth_version=admins.auth_version+1 RETURNING id`,
      [randomUUID(), email, name.trim(), passwordHash, avatar],
    );
    await client.query(
      "UPDATE admin_sessions SET revoked_at=COALESCE(revoked_at,now()) WHERE admin_id=$1",
      [admin.id],
    );
    await client.query("COMMIT");
    return admin.id as string;
  } catch (error) {
    await client.query("ROLLBACK");
    throw error;
  } finally {
    client.release();
  }
}

if (process.argv[1]?.endsWith("/manage-admin.js")) {
  config({ path: resolve(backendRoot, ".env"), quiet: true });
  const owner = new Pool({
    connectionString: process.env.MIGRATE_DATABASE_URL,
    max: 1,
  });
  try {
    if (!process.env.MIGRATE_DATABASE_URL)
      throw new Error("Missing MIGRATE_DATABASE_URL");
    const {
      rows: [role],
    } = await owner.query("SELECT current_user AS name");
    if (role.name !== "dilki_owner")
      throw new Error("Admin maintenance requires the migration role.");
    const [command, email, name, avatar] = process.argv.slice(2);
    if (command === "grant") {
      if (!process.env.ADMIN_DATABASE_URL)
        throw new Error("Missing ADMIN_DATABASE_URL");
      const url = new URL(process.env.ADMIN_DATABASE_URL);
      await grantAdminDatabase(owner, decodeURIComponent(url.username));
      console.log("Restricted admin database grants installed.");
    } else if (
      command === "users" &&
      email &&
      ["users_read", "users_manage", "users_delete"].includes(name) &&
      ["on", "off"].includes(avatar)
    ) {
      // The column is selected from this fixed allowlist; email/value stay bound parameters.
      await owner.query(`UPDATE admins SET ${name}=$2 WHERE email=$1`, [
        email.toLowerCase(),
        avatar === "on",
      ]);
      console.log(
        "User-management permission updated. Read access is required separately.",
      );
    } else if (
      command === "payouts" &&
      email &&
      ["kyc", "operations", "both", "off"].includes(name)
    ) {
      await owner.query(
        "UPDATE admins SET kyc_review=$2,payout_review=$3 WHERE email=$1",
        [
          email.toLowerCase(),
          ["kyc", "both"].includes(name),
          ["operations", "both"].includes(name),
        ],
      );
      console.log("Test payout review permissions updated.");
    } else if (
      command === "finance" &&
      email &&
      ["read", "write", "off"].includes(name)
    ) {
      await owner.query(
        "UPDATE admins SET finance_read=$2,pricing_write=$3 WHERE email=$1",
        [email.toLowerCase(), name !== "off", name === "write"],
      );
      console.log("Commercial permissions updated.");
    } else if (command === "save" && email && name) {
      let password: string;
      if (process.stdin.isTTY) {
        let hidden = false;
        const output = new Writable({
          write(chunk, _encoding, done) {
            if (!hidden) process.stdout.write(chunk);
            done();
          },
        });
        const input = createInterface({
          input: process.stdin,
          output,
          terminal: true,
        });
        process.stdout.write("Admin password (15+ characters): ");
        hidden = true;
        password = await input.question("");
        input.close();
        process.stdout.write("\n");
      } else {
        const chunks: Buffer[] = [];
        for await (const chunk of process.stdin) {
          chunks.push(Buffer.from(chunk));
          if (chunks.reduce((n, c) => n + c.length, 0) > 1024)
            throw new Error("Password input too long");
        }
        password = Buffer.concat(chunks)
          .toString("utf8")
          .replace(/\r?\n$/, "");
      }
      await saveAdmin(owner, email, name, password, avatar ?? null);
      console.log(
        "Admin saved. Existing sessions and pending codes are invalidated.",
      );
    } else
      throw new Error(
        "Usage: admin:manage grant | finance <email> read|write|off | payouts <email> kyc|operations|both|off | users <email> users_read|users_manage|users_delete on|off | save <email> <name> [https-avatar-url]",
      );
  } catch (error) {
    // Database and provider errors can contain credentials; do not print native errors.
    console.error(
      error instanceof Error && !("code" in error)
        ? error.message
        : "Admin maintenance failed.",
    );
    process.exitCode = 1;
  } finally {
    await owner.end();
  }
}
