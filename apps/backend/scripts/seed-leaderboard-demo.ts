import "reflect-metadata";
import { config } from "dotenv";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";
import {
  backendRoot,
  Environment,
} from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import {
  WalletService,
  exact,
} from "../src/modules/wallet/application/wallet.service.js";
import type { WalletGateway } from "../src/modules/wallet/infrastructure/razorpay-gateway.js";
import { leaderboardBounds } from "../src/modules/leaderboard/application/get-host-leaderboard.use-case.js";
import { leaderboardPeriods } from "../src/modules/leaderboard/api/dto/get-host-leaderboard.request.js";

type Options = { apply: boolean; remove?: boolean; date?: string };

/** Explicit local fixtures. They never charge a customer or claim a real call/chat occurred. */
export async function seedLeaderboardDemo(
  wallet: WalletService,
  options: Options,
) {
  if (
    !["local", "test"].includes(wallet.env.appEnv) ||
    (!wallet.enabled && !options.remove)
  )
    throw new Error(
      "Leaderboard demo credits require the enabled local/test wallet",
    );
  if (
    options.date &&
    (!options.remove || !/^\d{4}-\d{2}-\d{2}$/.test(options.date))
  )
    throw new Error("--date=YYYY-MM-DD is only supported with --remove");
  const [{ now }] = await wallet.db.$queryRaw<
    { now: Date }[]
  >`SELECT statement_timestamp() AS now`;
  const today = new Date(now.getTime() + 330 * 60_000)
    .toISOString()
    .slice(0, 10);
  const date = options.date ?? today;
  if (
    !Number.isFinite(Date.parse(`${date}T00:00:00Z`)) ||
    new Date(`${date}T00:00:00Z`).toISOString().slice(0, 10) !== date
  )
    throw new Error("Invalid demo date");
  const hosts = (
    await wallet.db.$queryRaw<
      { id: string; name: string; eligible: boolean }[]
    >`
    SELECT u.id,u.nickname AS name,EXISTS(SELECT 1 FROM discovery_hosts d WHERE d.id=u.id) AS eligible
    FROM users u JOIN host_profiles h ON h.user_id=u.id
    WHERE (${options.remove === true} OR (u.role='HOST' AND u.status='ACTIVE'))
      AND u.nickname IS NOT NULL ORDER BY eligible DESC,u.nickname,u.id`
  ).filter((host) => options.remove || wallet.admits(host.id));
  const credits = hosts.map((host, index) => ({
    ...host,
    amount_paise:
      [28450, 23180, 19725][index] ??
      Math.max(1000, 19725 - (index - 2) * 1000),
  }));
  let posted = 0;
  if (options.apply)
    await wallet.db.$transaction(
      async (tx) => {
        await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtextextended(${`leaderboard-demo:${date}`},0))`;
        const pricing = await wallet.pricing(tx);
        for (const host of credits) {
          const operation = `local-leaderboard-demo:v1:${date}:${host.id}`;
          const target = options.remove ? `${operation}:reversal` : operation;
          const [existing] = await tx.$queryRaw<
            { id: string }[]
          >`SELECT id FROM ledger_journals WHERE operation_key=${target}`;
          if (existing) continue;
          let amount = host.amount_paise,
            pricingId = pricing.id;
          if (options.remove) {
            const [original] = await tx.$queryRaw<
              { amount: bigint; pricing_version_id: string }[]
            >`
          SELECT l.amount,j.pricing_version_id FROM ledger_journals j
          JOIN ledger_lines l ON l.journal_id=j.id JOIN ledger_accounts a ON a.id=l.account_id
          WHERE j.operation_key=${operation} AND j.source='LOCAL_DEMO' AND j.realm='TEST'
          AND a.owner_id=${host.id}::uuid AND a.kind='EARNINGS' AND a.unit='INR_PAISE'`;
            if (!original) continue;
            amount = -exact(original.amount);
            pricingId = original.pricing_version_id;
          }
          await wallet.post(
            tx,
            host.id,
            "EARNINGS",
            "INR_PAISE",
            amount,
            target,
            "LOCAL_DEMO",
            `leaderboard-demo:${date}`,
            pricingId,
          );
          posted++;
        }
      },
      { timeout: 30_000 },
    );
  return {
    date,
    posted,
    applied: options.apply,
    reversed: options.remove === true,
    credits,
    now,
  };
}

async function main() {
  config({ path: resolve(backendRoot, ".env"), quiet: true });
  const args = process.argv.slice(2);
  if (
    args.some(
      (arg) =>
        !["--apply", "--remove"].includes(arg) && !arg.startsWith("--date="),
    )
  )
    throw new Error(
      "Use --apply to seed today, or --apply --remove [--date=YYYY-MM-DD] to reverse",
    );
  const env = new Environment(process.env),
    db = new Database(env),
    cache = new ValkeyClient(env);
  const noPayments = new Proxy(
    {},
    {
      get() {
        throw new Error("Demo credits must never call a payment provider");
      },
    },
  ) as WalletGateway;
  try {
    const result = await seedLeaderboardDemo(
      new WalletService(db, env, noPayments),
      {
        apply: args.includes("--apply"),
        remove: args.includes("--remove"),
        date: args.find((a) => a.startsWith("--date="))?.slice(7),
      },
    );
    if (result.applied) {
      await cache.connect();
      await cache.redis.del(
        ...leaderboardPeriods.map(
          (period) =>
            `leaderboard:v1:TEST:${period}:${leaderboardBounds(period, result.now).from.toISOString()}`,
        ),
      );
    }
    console.log(
      JSON.stringify({ ...result, now: result.now.toISOString() }, null, 2),
    );
  } finally {
    cache.onModuleDestroy();
    await db.$disconnect();
  }
}

if (
  process.argv[1] &&
  import.meta.url === pathToFileURL(resolve(process.argv[1])).href
)
  await main();
