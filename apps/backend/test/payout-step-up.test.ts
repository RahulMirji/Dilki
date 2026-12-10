import "reflect-metadata";
import { after, before, test } from "node:test";
import assert from "node:assert/strict";
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";
import { setTimeout as delay } from "node:timers/promises";
import { config } from "dotenv";
import { Pool } from "pg";
import {
  backendRoot,
  Environment,
} from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { OtpPolicy } from "../src/modules/auth/domain/otp-policy.js";
import { FakeOtpProvider } from "../src/modules/auth/infrastructure/fake-otp.provider.js";
import { ValkeyOtpStore } from "../src/modules/auth/infrastructure/valkey-otp.store.js";
import {
  ProviderFailure,
  type ClientContext,
} from "../src/modules/auth/application/ports.js";
import { tokenHash } from "../src/modules/auth/infrastructure/token-signer.js";
import {
  PayoutStepUpService,
  type PayoutStepUpPurpose,
} from "../src/modules/payouts/application/payout-step-up.service.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
const database = `dilki_payout_stepup_test_${process.pid}`;
const namespace = `payout-stepup-test-${randomUUID()}:`;
let admin: Pool,
  owner: Pool,
  db: Database,
  redis: ValkeyClient,
  env: Environment,
  otp: ValkeyOtpStore;
let policy: OtpPolicy,
  service: PayoutStepUpService,
  created = false,
  nextPhone = 7100000000;

class TestOtpProvider extends FakeOtpProvider {
  failNext?: "REJECTED" | "UNKNOWN" | "NATIVE";
  afterNextSend?: () => Promise<void>;
  override async send(phone: string, code: string): Promise<null> {
    await super.send(phone, code);
    const failure = this.failNext,
      afterSend = this.afterNextSend;
    this.failNext = undefined;
    this.afterNextSend = undefined;
    await afterSend?.();
    if (failure === "NATIVE")
      throw new Error("https://provider.invalid/private-key-and-otp");
    if (failure) throw new ProviderFailure(failure);
    return null;
  }
}
const provider = new TestOtpProvider();
type Host = {
  id: string;
  session: string;
  phone: string;
  phoneHash: string;
  ctx: ClientContext;
};
type Sent = Awaited<ReturnType<PayoutStepUpService["send"]>>;

before(async () => {
  const migration = new URL(process.env.MIGRATE_DATABASE_URL!),
    runtime = new URL(process.env.DATABASE_URL!);
  admin = new Pool({ connectionString: migration.toString() });
  await admin.query(`CREATE DATABASE ${database} OWNER dilki_owner`);
  created = true;
  migration.pathname = runtime.pathname = "/" + database;
  owner = new Pool({ connectionString: migration.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  const values = {
    ...process.env,
    MIGRATE_DATABASE_URL: migration.toString(),
    DATABASE_URL: runtime.toString(),
    APP_ENV: "test",
    HOST: "127.0.0.1",
    OTP_PROVIDER: "fake",
    OTP_TEST_NUMBERS: "",
    APP_CHECK_MODE: "off",
    REDIS_KEY_PREFIX: namespace,
    OTP_MAX_ATTEMPTS: "5",
    OTP_TTL_S: "300",
    OTP_RESEND_S: "60",
    OTP_RESEND_MAX_S: "480",
    OTP_LOCK_S: "900",
    OTP_SEND_PER_PHONE_PER_H: "5",
    OTP_SEND_PER_IP_PER_H: "10000",
    OTP_SEND_PER_DEVICE_PER_H: "10000",
    OTP_SEND_PER_SUBNET_PER_H: "10000",
    OTP_VERIFY_PER_IP_PER_MIN: "10000",
    OTP_VERIFY_PER_DEVICE_PER_MIN: "10000",
    OTP_HOURLY_SEND_CAP: "10000",
    OTP_DAILY_SEND_CAP: "10000",
    OUTBOUND_DELIVERY_MODE: "capture",
  };
  for (let i = 0; i < 2; i++)
    execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
      cwd: backendRoot,
      env: values,
      stdio: "pipe",
    });
  env = new Environment(values);
  db = new Database(env);
  await db.$connect();
  redis = new ValkeyClient(env);
  await redis.connect();
  otp = new ValkeyOtpStore(env, redis);
  policy = new OtpPolicy({
    otp: env.required("OTP_HMAC_KEY"),
    phone: env.required("PHONE_HASH_KEY"),
    ip: env.required("IP_HASH_KEY"),
  });
  service = new PayoutStepUpService(db, env, policy, provider, otp);
});

after(async () => {
  try {
    if (redis) {
      const keys = await redis.redis.keys(namespace + "*");
      if (keys.length) await redis.redis.del(...keys);
    }
  } finally {
    redis?.onModuleDestroy();
    await Promise.all([db?.$disconnect(), owner?.end()]);
    try {
      if (created) {
        const deadline = Date.now() + 5000;
        while (
          (
            await admin.query(
              "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
              [database],
            )
          ).rows[0].n
        ) {
          assert(
            Date.now() < deadline,
            "Payout step-up test connections did not drain",
          );
          await delay(20);
        }
        await admin.query(`DROP DATABASE ${database}`);
      }
    } finally {
      await admin?.end();
    }
  }
});

async function host(): Promise<Host> {
  const id = randomUUID(),
    session = randomUUID(),
    phone = "+91" + nextPhone++,
    device = randomUUID();
  const phoneHash = policy.hashPhone(phone);
  await owner.query(
    `INSERT INTO users(id,phone_e164,phone_hash,role,onboarding_step,nickname,legal_acceptance_required)
    VALUES($1,$2,$3,'HOST','DONE','Step-up fixture',false)`,
    [id, phone, phoneHash],
  );
  await owner.query(
    `INSERT INTO devices(id,user_id,device_id,platform,app_version) VALUES($1,$2,$1,'ANDROID','1.0.0+1')`,
    [device, id],
  );
  await owner.query(
    `INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,clock_timestamp()+interval '1 hour')`,
    [session, id, device],
  );
  return {
    id,
    session,
    phone,
    phoneHash,
    ctx: {
      deviceId: device,
      ip: "127.0.0.1",
      locale: "en",
      appVersion: "1.0.0+1",
    },
  };
}
async function intent(user: Host, purpose: PayoutStepUpPurpose = "WITHDRAWAL") {
  const id = randomUUID(),
    payload =
      purpose === "WITHDRAWAL"
        ? { quote_id: randomUUID(), request_key: randomUUID() }
        : { draft_ref: randomUUID() };
  const fingerprint = createHash("sha256")
    .update(JSON.stringify(payload))
    .digest("hex");
  await owner.query(
    `INSERT INTO payout_action_intents(id,account_id,session_id,device_id,purpose,fingerprint,payload,expires_at)
    VALUES($1,$2,$3,$4,$5,$6,$7::jsonb,clock_timestamp()+interval '10 minutes')`,
    [
      id,
      user.id,
      user.session,
      user.ctx.deviceId,
      purpose,
      fingerprint,
      JSON.stringify(payload),
    ],
  );
  return { id, purpose, fingerprint };
}
const clearCooldown = (user: Host) =>
  redis.redis.del(namespace + "otp:cooldown:" + user.phoneHash);
const codeFor = (user: Host) =>
  provider.outbox.findLast((row) => row.phone === user.phone)!.code;
const send = async (user: Host, action: Awaited<ReturnType<typeof intent>>) => {
  await clearCooldown(user);
  return service.send(
    user.id,
    user.session,
    user.ctx,
    action.purpose,
    action.id,
  );
};
const verify = (
  user: Host,
  action: Awaited<ReturnType<typeof intent>>,
  sent: Sent,
  code = codeFor(user),
) =>
  service.verify(
    user.id,
    user.session,
    user.ctx,
    action.purpose,
    action.id,
    sent.challenge.challenge_id,
    code,
  );
const consume = (
  user: Host,
  action: Awaited<ReturnType<typeof intent>>,
  token: string,
) =>
  db.$transaction((tx) =>
    service.consume(
      tx,
      user.id,
      user.session,
      user.ctx.deviceId,
      action.purpose,
      action.id,
      token,
    ),
  );
const errorCode = (code: string) => (error: unknown) =>
  !!error &&
  typeof error === "object" &&
  "code" in error &&
  error.code === code;

test("registered-phone proof is hashed, intent-bound and consumed atomically with the caller transaction", async () => {
  const user = await host(),
    action = await intent(user),
    sent = await send(user, action),
    code = codeFor(user);
  assert.equal(sent.intent_id, action.id);
  assert.equal(sent.challenge.code_length, 6);
  assert(sent.challenge.resend_after_seconds >= 60);
  assert.equal(
    sent.challenge.masked_destination,
    "+91 ••••••" + user.phone.slice(-4),
  );
  const proof = await verify(user, action, sent, code);
  assert.match(proof.step_up_token, /^[A-Za-z0-9_-]{43}$/);
  const row = (
    await owner.query(
      "SELECT token_hash,token_expires_at,intent_id FROM account_step_ups WHERE id=$1",
      [sent.challenge.challenge_id],
    )
  ).rows[0];
  assert.match(row.token_hash, /^[a-f0-9]{64}$/);
  assert.notEqual(row.token_hash, proof.step_up_token);
  assert.equal(row.intent_id, action.id);
  assert.notEqual(row.token_hash, tokenHash(proof.step_up_token));
  await assert.rejects(
    db.$transaction(async (tx) => {
      await service.consume(
        tx,
        user.id,
        user.session,
        user.ctx.deviceId,
        action.purpose,
        action.id,
        proof.step_up_token,
      );
      throw new Error("Reservation rejected after proof validation");
    }),
    /Reservation rejected/,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT consumed_at FROM payout_action_intents WHERE id=$1",
        [action.id],
      )
    ).rows[0].consumed_at,
    null,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT consumed_at FROM account_step_ups WHERE id=$1",
        [sent.challenge.challenge_id],
      )
    ).rows[0].consumed_at,
    null,
  );
  await consume(user, action, proof.step_up_token);
  await assert.rejects(
    consume(user, action, proof.step_up_token),
    errorCode("STEP_UP_INVALID"),
  );
  const audit = (
    await owner.query(
      "SELECT purpose,status,phone_hash FROM sms_deliveries WHERE phone_hash=$1",
      [user.phoneHash],
    )
  ).rows;
  assert.deepEqual(audit, [
    { purpose: "WITHDRAWAL", status: "SENT", phone_hash: user.phoneHash },
  ]);
});

test("active host session and actual device own every prepared action", async () => {
  const user = await host(),
    other = await host(),
    action = await intent(user);
  await assert.rejects(
    service.send(other.id, other.session, other.ctx, action.purpose, action.id),
    errorCode("PAYOUT_INTENT_INVALID"),
  );
  await assert.rejects(
    service.send(
      user.id,
      user.session,
      { ...user.ctx, deviceId: randomUUID() },
      action.purpose,
      action.id,
    ),
    errorCode("AUTH_UNAUTHENTICATED"),
  );
  await owner.query("UPDATE users SET role='USER' WHERE id=$1", [user.id]);
  await assert.rejects(send(user, action), errorCode("HOST_ACCOUNT_REQUIRED"));
  await owner.query(
    "UPDATE users SET role='HOST',status='SUSPENDED' WHERE id=$1",
    [user.id],
  );
  await assert.rejects(send(user, action), errorCode("ACCOUNT_RESTRICTED"));
  await owner.query("UPDATE users SET status='ACTIVE' WHERE id=$1", [user.id]);
  await owner.query(
    "UPDATE sessions SET revoked_at=clock_timestamp() WHERE id=$1",
    [user.session],
  );
  await assert.rejects(send(user, action), errorCode("AUTH_UNAUTHENTICATED"));
  assert(!provider.outbox.some((row) => row.phone === user.phone));
});

test("another purpose intent session device or changed fingerprint cannot spend a proof", async () => {
  const user = await host(),
    action = await intent(user),
    method = await intent(user, "PAYOUT_METHOD_CHANGE"),
    different = await intent(user);
  const sent = await send(user, action),
    code = codeFor(user);
  await assert.rejects(
    service.verify(
      user.id,
      user.session,
      user.ctx,
      method.purpose,
      method.id,
      sent.challenge.challenge_id,
      code,
    ),
    errorCode("AUTH_OTP_EXPIRED"),
  );
  await assert.rejects(
    service.verify(
      user.id,
      user.session,
      user.ctx,
      action.purpose,
      different.id,
      sent.challenge.challenge_id,
      code,
    ),
    errorCode("AUTH_OTP_EXPIRED"),
  );
  const { step_up_token: token } = await verify(user, action, sent, code);
  await assert.rejects(
    consume(user, method, token),
    errorCode("STEP_UP_INVALID"),
  );
  await assert.rejects(
    consume(user, different, token),
    errorCode("STEP_UP_INVALID"),
  );
  await assert.rejects(
    db.$transaction((tx) =>
      service.consume(
        tx,
        user.id,
        user.session,
        randomUUID(),
        action.purpose,
        action.id,
        token,
      ),
    ),
    errorCode("AUTH_UNAUTHENTICATED"),
  );
  const alternate = randomUUID(),
    alternateDevice = randomUUID();
  await owner.query(
    "INSERT INTO devices(id,user_id,device_id,platform,app_version) VALUES($1,$2,$1,'ANDROID','1.0.0+1')",
    [alternateDevice, user.id],
  );
  await owner.query(
    "INSERT INTO sessions(id,user_id,device_id,expires_at) VALUES($1,$2,$3,clock_timestamp()+interval '1 hour')",
    [alternate, user.id, alternateDevice],
  );
  await assert.rejects(
    db.$transaction((tx) =>
      service.consume(
        tx,
        user.id,
        alternate,
        alternateDevice,
        action.purpose,
        action.id,
        token,
      ),
    ),
    errorCode("STEP_UP_INVALID"),
  );
  await owner.query(
    "UPDATE payout_action_intents SET fingerprint=$2 WHERE id=$1",
    [action.id, "b".repeat(64)],
  );
  await assert.rejects(
    consume(user, action, token),
    errorCode("STEP_UP_INVALID"),
  );
  await owner.query(
    "UPDATE payout_action_intents SET fingerprint=$2 WHERE id=$1",
    [action.id, action.fingerprint],
  );
  await consume(user, action, token);
});

test("resending invalidates only the same purpose and intent while deletion and other proofs survive", async () => {
  const user = await host(),
    method = await intent(user, "PAYOUT_METHOD_CHANGE"),
    first = await intent(user),
    second = await intent(user);
  const deletion = randomUUID(),
    deletionToken = randomBytes(32).toString("base64url");
  await owner.query(
    `INSERT INTO account_step_ups(id,user_id,session_id,device_id,purpose,expires_at,verified_at,token_hash,token_expires_at)
    VALUES($1,$2,$3,$4,'ACCOUNT_DELETION',clock_timestamp()+interval '5 minutes',clock_timestamp(),$5,clock_timestamp()+interval '5 minutes')`,
    [
      deletion,
      user.id,
      user.session,
      user.ctx.deviceId,
      tokenHash(deletionToken),
    ],
  );
  const methodSent = await send(user, method),
    methodToken = (await verify(user, method, methodSent)).step_up_token;
  const firstSent = await send(user, first),
    firstToken = (await verify(user, first, firstSent)).step_up_token;
  const secondSent = await send(user, second),
    secondToken = (await verify(user, second, secondSent)).step_up_token;
  const replacement = await send(user, first),
    replacementCode = codeFor(user);
  await assert.rejects(
    consume(user, first, firstToken),
    errorCode("STEP_UP_INVALID"),
  );
  await assert.rejects(
    verify(user, first, firstSent, replacementCode),
    errorCode("AUTH_OTP_EXPIRED"),
  );
  const unchanged = (
    await owner.query(
      "SELECT token_hash,token_expires_at>clock_timestamp() valid FROM account_step_ups WHERE id=$1",
      [deletion],
    )
  ).rows[0];
  assert.equal(unchanged.token_hash, tokenHash(deletionToken));
  assert.equal(unchanged.valid, true);
  await consume(user, method, methodToken);
  await consume(user, second, secondToken);
  await consume(
    user,
    first,
    (await verify(user, first, replacement, replacementCode)).step_up_token,
  );
});

test("five wrong guesses lock all payout purposes on the same phone/device", async () => {
  const user = await host(),
    actions = [await intent(user), await intent(user, "PAYOUT_METHOD_CHANGE")];
  const sent = [await send(user, actions[0])],
    codes = [codeFor(user)];
  sent.push(await send(user, actions[1]));
  codes.push(codeFor(user));
  for (let attempt = 0; attempt < 5; attempt++) {
    const index = attempt % 2,
      wrong = ((Number(codes[index]) + 1) % 1_000_000)
        .toString()
        .padStart(6, "0");
    await assert.rejects(
      verify(user, actions[index], sent[index], wrong),
      errorCode(attempt === 4 ? "AUTH_OTP_LOCKED" : "AUTH_OTP_INVALID"),
    );
  }
  await assert.rejects(
    verify(user, actions[1], sent[1], codes[1]),
    errorCode("AUTH_OTP_LOCKED"),
  );
});

test("payout sends share phone spend and cooldown budgets with login", async () => {
  const user = await host(),
    action = await intent(user),
    other = await intent(user, "PAYOUT_METHOD_CHANGE");
  const previous = env.values.OTP_SEND_PER_PHONE_PER_H;
  env.values.OTP_SEND_PER_PHONE_PER_H = "2";
  try {
    await otp.reserve(
      user.phoneHash,
      policy.hmac(user.phone, "login-fixture"),
      user.ctx,
      policy.hashIp(user.ctx.ip),
      policy.hashSubnet(user.ctx.ip),
    );
    await assert.rejects(
      service.send(user.id, user.session, user.ctx, action.purpose, action.id),
      errorCode("AUTH_OTP_RATE_LIMITED"),
    );
    await clearCooldown(user);
    await service.send(
      user.id,
      user.session,
      user.ctx,
      action.purpose,
      action.id,
    );
    await clearCooldown(user);
    await assert.rejects(
      service.send(user.id, user.session, user.ctx, other.purpose, other.id),
      errorCode("AUTH_OTP_RATE_LIMITED"),
    );
  } finally {
    env.values.OTP_SEND_PER_PHONE_PER_H = previous;
  }
});

test("expired challenges intents and tokens use database time even when the application clock is stale", async () => {
  const user = await host(),
    action = await intent(user),
    sent = await send(user, action),
    code = codeFor(user);
  await owner.query(
    "UPDATE account_step_ups SET expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [sent.challenge.challenge_id],
  );
  const actualNow = Date.now;
  try {
    Date.now = () => 0;
    await assert.rejects(
      verify(user, action, sent, code),
      errorCode("AUTH_OTP_EXPIRED"),
    );
  } finally {
    Date.now = actualNow;
  }
  const fresh = await send(user, action),
    token = (await verify(user, action, fresh)).step_up_token;
  await owner.query(
    "UPDATE account_step_ups SET token_expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [fresh.challenge.challenge_id],
  );
  try {
    Date.now = () => 0;
    await assert.rejects(
      consume(user, action, token),
      errorCode("STEP_UP_INVALID"),
    );
  } finally {
    Date.now = actualNow;
  }
  await owner.query(
    "UPDATE payout_action_intents SET expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",
    [action.id],
  );
  await assert.rejects(send(user, action), errorCode("PAYOUT_INTENT_INVALID"));
});

test("changing an intent fingerprint after send invalidates its original OTP namespace", async () => {
  const user = await host(),
    action = await intent(user),
    sent = await send(user, action),
    code = codeFor(user);
  await owner.query(
    "UPDATE payout_action_intents SET fingerprint=$2 WHERE id=$1",
    [action.id, "c".repeat(64)],
  );
  await assert.rejects(
    verify(user, action, sent, code),
    errorCode("AUTH_OTP_EXPIRED"),
  );
});

test("definite provider rejection expires only that challenge while unknown delivery remains verifiable", async () => {
  const rejected = await host(),
    rejectedIntent = await intent(rejected);
  let rejectedToken: string | undefined;
  provider.afterNextSend = async () => {
    const prepared = (
      await owner.query(
        "SELECT id FROM account_step_ups WHERE user_id=$1 ORDER BY created_at DESC LIMIT 1",
        [rejected.id],
      )
    ).rows[0];
    rejectedToken = (
      await service.verify(
        rejected.id,
        rejected.session,
        rejected.ctx,
        rejectedIntent.purpose,
        rejectedIntent.id,
        prepared.id,
        codeFor(rejected),
      )
    ).step_up_token;
  };
  provider.failNext = "REJECTED";
  await assert.rejects(
    send(rejected, rejectedIntent),
    errorCode("AUTH_OTP_SEND_FAILED"),
  );
  const failed = (
    await owner.query(
      "SELECT id,expires_at<=clock_timestamp() expired FROM account_step_ups WHERE user_id=$1",
      [rejected.id],
    )
  ).rows[0];
  assert.equal(failed.expired, true);
  assert(rejectedToken);
  await assert.rejects(
    consume(rejected, rejectedIntent, rejectedToken),
    errorCode("STEP_UP_INVALID"),
  );
  await assert.rejects(
    service.verify(
      rejected.id,
      rejected.session,
      rejected.ctx,
      rejectedIntent.purpose,
      rejectedIntent.id,
      failed.id,
      codeFor(rejected),
    ),
    errorCode("AUTH_OTP_EXPIRED"),
  );

  const uncertain = await host(),
    uncertainIntent = await intent(uncertain);
  provider.failNext = "NATIVE";
  let recovered: Sent | undefined;
  await assert.rejects(send(uncertain, uncertainIntent), (error: unknown) => {
    if (
      !error ||
      typeof error !== "object" ||
      !("code" in error) ||
      error.code !== "AUTH_OTP_SEND_FAILED" ||
      !("details" in error)
    )
      return false;
    recovered = error.details as Sent;
    assert(!JSON.stringify(error).includes("private-key-and-otp"));
    return true;
  });
  assert(recovered);
  await consume(
    uncertain,
    uncertainIntent,
    (await verify(uncertain, uncertainIntent, recovered)).step_up_token,
  );
  const audit = (
    await owner.query("SELECT status FROM sms_deliveries WHERE phone_hash=$1", [
      uncertain.phoneHash,
    ])
  ).rows;
  assert.deepEqual(audit, [{ status: "UNKNOWN" }]);
});

test("an old rejected provider response cannot invalidate a newer resend", async () => {
  const user = await host(),
    action = await intent(user);
  let replacement: Sent | undefined;
  provider.failNext = "REJECTED";
  provider.afterNextSend = async () => {
    replacement = await send(user, action);
  };
  await assert.rejects(send(user, action), errorCode("AUTH_OTP_SEND_FAILED"));
  assert(replacement);
  await consume(
    user,
    action,
    (await verify(user, action, replacement)).step_up_token,
  );
});

test("logout and account restriction prevent proof consumption without burning a still-pending intent", async () => {
  const user = await host(),
    action = await intent(user),
    sent = await send(user, action),
    token = (await verify(user, action, sent)).step_up_token;
  await owner.query("UPDATE users SET status='SUSPENDED' WHERE id=$1", [
    user.id,
  ]);
  await assert.rejects(
    consume(user, action, token),
    errorCode("ACCOUNT_RESTRICTED"),
  );
  await owner.query("UPDATE users SET status='ACTIVE' WHERE id=$1", [user.id]);
  await owner.query(
    "UPDATE sessions SET revoked_at=clock_timestamp() WHERE id=$1",
    [user.session],
  );
  await assert.rejects(
    consume(user, action, token),
    errorCode("AUTH_UNAUTHENTICATED"),
  );
  assert.equal(
    (
      await owner.query(
        "SELECT consumed_at FROM payout_action_intents WHERE id=$1",
        [action.id],
      )
    ).rows[0].consumed_at,
    null,
  );
});

test("two concurrent protected transactions can consume a proof only once", async () => {
  const user = await host(),
    action = await intent(user),
    sent = await send(user, action),
    token = (await verify(user, action, sent)).step_up_token;
  const results = await Promise.allSettled([
    consume(user, action, token),
    consume(user, action, token),
  ]);
  assert.equal(
    results.filter((result) => result.status === "fulfilled").length,
    1,
  );
  const rejected = results.find(
    (result) => result.status === "rejected",
  ) as PromiseRejectedResult;
  assert.equal(rejected.reason.code, "STEP_UP_INVALID");
});
