import { Ajv2020 } from "ajv/dist/2020.js";
import addFormats from "ajv-formats";
import { PrismaCallsRepository } from "../src/modules/calls/infrastructure/prisma-calls.repository.js";
import { ChatService } from "../src/modules/chat/application/chat.service.js";
import "reflect-metadata";
import { after, before, test } from "node:test";
import assert from "node:assert/strict";
import { randomUUID } from "node:crypto";
import { execFileSync } from "node:child_process";
import { resolve } from "node:path";
import { mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { setTimeout as delay } from "node:timers/promises";
import { config } from "dotenv";
import { Pool } from "pg";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { createApp } from "../src/bootstrap.js";
import {
  backendRoot,
  Environment,
} from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { OtpProvider } from "../src/modules/auth/application/ports.js";
import { FakeOtpProvider } from "../src/modules/auth/infrastructure/fake-otp.provider.js";
import { CallRatingsService } from "../src/modules/calls/application/call-ratings.service.js";
import { CallsService } from "../src/modules/calls/application/calls.service.js";
import { ContentController } from "../src/modules/help/api/help.controller.js";
import { StrikesService } from "../src/modules/safety/application/strikes.service.js";
import {
  issueWarning,
  reverseWarning,
} from "../src/modules/safety/application/admin/warnings.js";
import { seedLegalSamples } from "../scripts/seed-legal-samples.js";
import { openapi } from "../src/platform/openapi/openapi.js";

config({ path: resolve(backendRoot, ".env"), quiet: true });
const database = `dilki_non_payout_test_${process.pid}`;
const namespace = `non-payout-test-${randomUUID()}:`;
let app: NestFastifyApplication,
  owner: Pool,
  admin: Pool,
  db: Database,
  redis: ValkeyClient;
let fake: FakeOtpProvider,
  mediaRoot: string,
  created = false;
let nextPhone = 6400000000;
type Account = {
  id: string;
  sessionId: string;
  refresh: string;
  auth: Record<string, string>;
};
type Method = "GET" | "POST" | "PUT" | "DELETE";
const send = (
  method: Method,
  path: string,
  account: Account,
  payload?: object,
  headers: Record<string, string> = {},
) =>
  app.inject({
    method,
    url: "/v1" + path,
    headers: { ...account.auth, ...headers },
    ...(payload === undefined ? {} : { payload }),
  });
const get = (
  path: string,
  account: Account,
  headers?: Record<string, string>,
) => send("GET", path, account, undefined, headers);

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
  mediaRoot = await mkdtemp(resolve(tmpdir(), "dilki-non-payout-media-"));
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migration.toString(),
    DATABASE_URL: runtime.toString(),
    APP_ENV: "test",
    HOST: "127.0.0.1",
    REDIS_KEY_PREFIX: namespace,
    OTP_PROVIDER: "fake",
    OTP_TEST_NUMBERS: "",
    APP_CHECK_MODE: "off",
    MEDIA_LOCAL_ROOT: mediaRoot,
    MEDIA_STORAGE_DRIVER: "local",
    MEDIA_SCANNER: "stub",
    MEDIA_MODERATION: "stub",
    LOCAL_VOICE_CALLS_ENABLED: "false",
    LOCAL_VOICE_RTC_CONFIG_PATH: "",
    WALLET_ENABLED: "false",
    LOCAL_CHAT_ENABLED: "false",
    LOCAL_CHAT_ACCOUNT_IDS: "",
    OUTBOUND_DELIVERY_MODE: "capture",
    DILKI_OPERATOR_NAME: "Integration Test Operator",
    DILKI_SUPPORT_EMAIL: "",
    DILKI_GRIEVANCE_EMAIL: "",
    DILKI_LICENCES_URL: "",
    PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
    PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
    AUTH_REQUESTS_PER_USER_PER_MIN: "10000",
    OTP_SEND_PER_IP_PER_H: "10000",
    OTP_SEND_PER_SUBNET_PER_H: "10000",
    OTP_SEND_PER_DEVICE_PER_H: "10000",
    OTP_SEND_PER_PHONE_PER_H: "10000",
    OTP_VERIFY_PER_IP_PER_MIN: "10000",
    OTP_VERIFY_PER_DEVICE_PER_MIN: "10000",
    OTP_HOURLY_SEND_CAP: "10000",
    OTP_DAILY_SEND_CAP: "10000",
  });
  for (let i = 0; i < 2; i++)
    execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
      cwd: backendRoot,
      env: process.env,
      stdio: "pipe",
    });
  await seedLegalSamples(owner, "test");
  app = await createApp(false);
  db = app.get(Database);
  redis = app.get(ValkeyClient);
  fake = app.get(OtpProvider);
  await redis.connect();
});

after(async () => {
  try {
    if (redis) {
      const keys = await redis.redis.keys(namespace + "*");
      if (keys.length) await redis.redis.del(...keys);
    }
  } finally {
    await Promise.all([app?.close(), owner?.end()]);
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
            "Non-payout database connections did not drain",
          );
          await delay(20);
        }
        await admin.query(`DROP DATABASE ${database}`);
      }
    } finally {
      await admin?.end();
      if (mediaRoot) await rm(mediaRoot, { recursive: true, force: true });
    }
  }
});

/** Authenticate normally, then use owner fixtures to complete unrelated onboarding without external media services. */
async function account(role: "USER" | "HOST" = "USER"): Promise<Account> {
  const phone = "+91" + nextPhone++,
    device = randomUUID();
  const headers = { "x-device-id": device, "x-app-version": "1.0.0+1" };
  const sent = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/send",
    headers,
    payload: { phone },
  });
  assert.equal(sent.statusCode, 200, sent.body);
  const code = fake.outbox.findLast((item) => item.phone === phone)!.code;
  const response = await app.inject({
    method: "POST",
    url: "/v1/auth/otp/verify",
    headers,
    payload: {
      phone,
      code,
      device: { id: device, platform: "ANDROID", app_version: "1.0.0+1" },
    },
  });
  assert.equal(response.statusCode, 200, response.body);
  const body = response.json(),
    id: string = body.session.account_id;
  await owner.query(
    `UPDATE users SET role=$2,intended_role=$2,onboarding_step='DONE',gender=$3,nickname=$4,
    date_of_birth='1998-01-01',state='KA',languages=ARRAY['en','kn'],profile_completed_at=clock_timestamp(),
    legal_acceptance_required=false,avatar_preset_id=$5 WHERE id=$1`,
    [
      id,
      role,
      role === "HOST" ? "FEMALE" : "MALE",
      "Integration_" + nextPhone,
      role === "HOST" ? "v1-female-01" : "v1-male-01",
    ],
  );
  await owner.query(
    `INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
    SELECT $1,id,$2,repeat('0',64) FROM legal_documents WHERE type IN('terms','host_terms')`,
    [id, device],
  );
  const session = (
    await owner.query(
      "SELECT id FROM sessions WHERE user_id=$1 AND device_id=$2 AND revoked_at IS NULL",
      [id, device],
    )
  ).rows[0];
  assert(session, "OTP login must persist the authenticated device session");
  return {
    id,
    sessionId: session.id,
    refresh: body.refresh_token,
    auth: { ...headers, authorization: "Bearer " + body.access_token },
  };
}

async function host() {
  const user = await account("HOST"),
    asset = randomUUID(),
    challenge = randomUUID(),
    verification = randomUUID();
  await owner.query(
    `INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at,video_enabled)
    VALUES($1,ARRAY['en','kn'],clock_timestamp(),clock_timestamp(),true)`,
    [user.id],
  );
  await owner.query(
    `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,sha256,byte_size)
    VALUES($1,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',1024,repeat('0',64),$3,$4,repeat('0',64),1024)`,
    [
      asset,
      user.id,
      `quarantine/${asset}.mp4`,
      `verification-videos/${asset}.mp4`,
    ],
  );
  await owner.query(
    `INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at)
    VALUES($1,$2,'en',ARRAY['one','two','three'],clock_timestamp()+interval '1 hour')`,
    [challenge, user.id],
  );
  await owner.query(
    `INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id)
    VALUES($1,$2,$3,$4,'APPROVED',clock_timestamp(),'integration-reviewer')`,
    [verification, user.id, asset, challenge],
  );
  return { ...user, verification };
}

async function endedCall(
  caller: Account,
  target: Account,
  seconds = 30,
  paid = true,
) {
  const id = randomUUID();
  await owner.query(
    `INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,
    idempotency_key,room_name,ring_expires_at,state,connected_at,ended_at,end_reason,billing_mode)
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,clock_timestamp()-interval '2 minutes','ENDED',
    clock_timestamp()-($10::int*interval '1 second'),clock_timestamp(),'HUNG_UP',$11)`,
    [
      id,
      caller.id,
      target.id,
      caller.sessionId,
      target.sessionId,
      caller.auth["x-device-id"],
      target.auth["x-device-id"],
      randomUUID(),
      "non-payout-" + id,
      seconds,
      paid ? "PAID_TEST" : "NON_BILLABLE",
    ],
  );
  await owner.query(
    `INSERT INTO call_media_intervals(call_id,mode,started_at,ended_at)
    SELECT id,'voice',connected_at,ended_at FROM call_sessions WHERE id=$1`,
    [id],
  );
  if (paid)
    await owner.query(
      `INSERT INTO call_usage_charges(call_id,sequence,mode,seconds,charged_subunits,host_earned_paise)
    VALUES($1,1,'voice',$2,0,0)`,
      [id, seconds],
    );
  return id;
}

async function warning(
  user: Account,
  target: Account,
  extra: Partial<Parameters<typeof issueWarning>[1]> = {},
) {
  return issueWarning(owner, {
    accountId: user.id,
    callId: await endedCall(user, target, 0, false),
    violation: "HARASSMENT",
    expiresAt: new Date(Date.now() + 86_400_000),
    actor: "integration-reviewer",
    operationId: randomUUID(),
    reason: "Reviewed integration fixture",
    ...extra,
  });
}

test("all eleven audited operations and three receipt support operations are registered and require authentication", async () => {
  const document = openapi(app),
    id = randomUUID();
  const routes: [Method, string][] = [
    ["PUT", "/hosts/{id}/favorite"],
    ["DELETE", "/hosts/{id}/favorite"],
    ["POST", "/calls/{id}/rating"],
    ["GET", "/help/articles"],
    ["POST", "/help/articles/{id}/feedback"],
    ["GET", "/safety"],
    ["GET", "/notices"],
    ["GET", "/strikes/pending"],
    ["POST", "/strikes/{id}/ack"],
    ["GET", "/app-info"],
    ["POST", "/wallet/receipts/export"],
    ["POST", "/wallet/receipts/email-challenges"],
    ["POST", "/wallet/receipts/email-challenges/{id}/verify"],
    ["GET", "/wallet/receipts/exports/{id}"],
  ];
  for (const [method, path] of routes) {
    assert(
      document.paths["/v1" + path]?.[
        method.toLowerCase() as "get" | "post" | "put" | "delete"
      ],
      `${method} ${path} missing from OpenAPI`,
    );
    const response = await app.inject({
      method,
      url: "/v1" + path.replaceAll("{id}", id),
      headers: { "x-device-id": randomUUID(), "x-app-version": "1.0.0+1" },
      ...(method === "POST" ? { payload: {} } : {}),
    });
    assert.equal(
      response.statusCode,
      401,
      `${method} ${path}: ${response.body}`,
    );
  }
});

test("Help Safety and About serve all five languages with explicit negotiation and no financial availability claims", async () => {
  const user = await account(),
    questions = new Set<string>(),
    titles = new Set<string>();
  for (const language of ["en", "hi", "kn", "ta", "te"]) {
    const headers = { "accept-language": language + "-IN" };
    const help = await get("/help/articles", user, headers),
      safety = await get("/safety", user, headers),
      about = await get("/app-info", user, headers);
    for (const response of [help, safety, about])
      assert.equal(response.statusCode, 200, response.body);
    const page = help.json();
    assert.equal(page.content_language, language);
    assert.equal(page.content_version, "2026-12-08");
    assert.equal(page.articles.length, 6);
    assert.equal(
      new Set(page.articles.map((row: { id: string }) => row.id)).size,
      6,
    );
    assert(
      page.articles.every(
        (row: { question: string; answer: string }) =>
          row.question.length > 5 && row.answer.length > 40,
      ),
    );
    questions.add(page.articles[0].question);
    assert.deepEqual(
      safety.json().helplines.map((row: { number: string }) => row.number),
      ["112", "1930"],
    );
    assert.equal(about.json().company.name, "Integration Test Operator");
    assert.equal(about.json().support, undefined);
    assert.deepEqual(
      about.json().legal.map((row: { type: string }) => row.type),
      ["terms", "privacy"],
    );
    titles.add(about.json().legal[0].title);
  }
  assert.equal(questions.size, 5);
  assert.equal(titles.size, 5);
  assert.equal(
    (
      await get("/help/articles", user, {
        "accept-language": "fr, ta-IN;q=0.9, en;q=0.1",
      })
    ).json().content_language,
    "ta",
  );
  assert.equal(
    (await get("/help/articles", user, { "accept-language": "fr" })).json()
      .content_language,
    "en",
  );
  const wallet = (await get("/help/articles?category=wallet", user)).json();
  assert(
    wallet.articles.length > 0 &&
      wallet.articles.every(
        (row: { category: string }) => row.category === "wallet",
      ),
  );
  assert.match(
    wallet.articles.find(
      (row: { id: string }) => row.id === "withdrawals-unavailable",
    ).answer,
    /not available yet/,
  );
  assert.equal(
    (await get("/help/articles?q=withdrawals", user)).json().articles.length,
    1,
  );
  // An active account cannot hold another country's phone under the current eligibility policy.
  await assert.rejects(
    owner.query("UPDATE users SET phone_e164='+447700900001' WHERE id=$1", [
      user.id,
    ]),
    (error: { code?: string }) => error.code === "23514",
  );
  assert.equal((await get("/safety", user)).json().region, "India");
});

test("About uses a nonempty local fallback for missing blank and whitespace operator names while production fails closed", async () => {
  const user = await account(),
    env = app.get(Environment),
    previous = env.values.DILKI_OPERATOR_NAME;
  try {
    for (const raw of [undefined, "", "   "]) {
      if (raw === undefined) delete env.values.DILKI_OPERATOR_NAME;
      else env.values.DILKI_OPERATOR_NAME = raw;
      const response = await get("/app-info", user);
      assert.equal(response.statusCode, 200, response.body);
      assert.equal(
        response.json().company.name,
        "Dilki local test environment",
      );
      assert.equal(response.json().test_content, true);

      // Construct only the configuration/controller; no production app or provider is started.
      const production = new ContentController(
        new Environment({
          ...env.values,
          APP_ENV: "production",
          OTP_PROVIDER: "two_factor",
          TWOFACTOR_API_KEY: "integration-test-key",
          TWOFACTOR_BASE_URL: "https://example.invalid",
          OTP_TEST_NUMBERS: "",
          APP_CHECK_MODE: "enforce",
          FIREBASE_PROJECT_ID: "integration-project",
          TRUSTED_PROXY_CIDRS: "127.0.0.1/32",
        }),
        db,
      );
      assert.throws(() => production.info("en"), {
        code: "APP_INFO_NOT_CONFIGURED",
        status: 503,
      });
    }
  } finally {
    if (previous === undefined) delete env.values.DILKI_OPERATOR_NAME;
    else env.values.DILKI_OPERATOR_NAME = previous;
  }
});

test("Help query limits and feedback validate and persist one current vote per account/article", async () => {
  const user = await account(),
    other = await account();
  for (const path of [
    "/help/articles?q=" + "x".repeat(121),
    "/help/articles?category=wallet&q=call",
  ])
    assert.equal((await get(path, user)).statusCode, 422);
  assert.equal(
    (await get("/help/articles?category=unknown", user)).statusCode,
    404,
  );
  assert.deepEqual(
    (await get("/help/articles?q=zzzznomatch", user)).json().articles,
    [],
  );
  assert.equal(
    (
      await send("POST", "/help/articles/missing/feedback", user, {
        helpful: true,
      })
    ).statusCode,
    404,
  );
  assert.equal(
    (
      await send("POST", "/help/articles/calls-start/feedback", user, {
        helpful: "yes",
      })
    ).statusCode,
    422,
  );
  for (const helpful of [true, true, false])
    assert.equal(
      (
        await send("POST", "/help/articles/calls-start/feedback", user, {
          helpful,
        })
      ).statusCode,
      204,
    );
  assert.equal(
    (
      await send("POST", "/help/articles/calls-start/feedback", other, {
        helpful: true,
      })
    ).statusCode,
    204,
  );
  const rows = (
    await owner.query(
      "SELECT account_id,helpful FROM help_feedback WHERE article_id=$1 ORDER BY account_id",
      ["calls-start"],
    )
  ).rows;
  assert.equal(rows.length, 2);
  assert.equal(rows.find((row) => row.account_id === user.id).helpful, false);
});

test("favorites are account-owned idempotent relationships reflected in real host profiles", async () => {
  const user = await account(),
    other = await account(),
    target = await host(),
    path = `/hosts/${target.id}/favorite`;
  const initial = await get(`/hosts/${target.id}`, user);
  assert.equal(initial.statusCode, 200, initial.body);
  assert.equal(initial.json().favorite, false);
  assert.equal(initial.json().favorite_enabled, true);
  for (let i = 0; i < 2; i++)
    assert.equal((await send("PUT", path, user)).statusCode, 204);
  assert.equal((await get(`/hosts/${target.id}`, user)).json().favorite, true);
  assert.equal(
    (await get(`/hosts/${target.id}`, other)).json().favorite,
    false,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM host_favorites WHERE account_id=$1 AND host_id=$2",
        [user.id, target.id],
      )
    ).rows[0].n,
    1,
  );
  assert.equal(
    (await send("PUT", `/hosts/${user.id}/favorite`, user)).statusCode,
    422,
  );
  assert.equal(
    (await send("PUT", `/hosts/${randomUUID()}/favorite`, user)).statusCode,
    404,
  );
  for (let i = 0; i < 2; i++)
    assert.equal((await send("DELETE", path, user)).statusCode, 204);
  assert.equal((await get(`/hosts/${target.id}`, user)).json().favorite, false);
});

test("blocking deletes a favorite and removal remains idempotent for a now-hidden host", async () => {
  const user = await account(),
    target = await host(),
    path = `/hosts/${target.id}/favorite`;
  assert.equal((await send("PUT", path, user)).statusCode, 204);
  const blocked = await send("POST", "/blocks", user, { user_id: target.id });
  assert.equal(blocked.statusCode, 200, blocked.body);
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM host_favorites WHERE account_id=$1 AND host_id=$2",
        [user.id, target.id],
      )
    ).rows[0].n,
    0,
  );
  assert.equal((await send("PUT", path, user)).statusCode, 403);
  assert.equal((await send("DELETE", path, user)).statusCode, 204);
  assert.equal((await get(`/hosts/${target.id}`, user)).statusCode, 404);
});

test("eligible paid-call ratings persist once, update aggregates and never replay a later unfavorite", async () => {
  const user = await account(),
    other = await account(),
    target = await host(),
    call = await endedCall(user, target, 35);
  const path = `/calls/${call}/rating`,
    body = {
      stars: 4,
      tags: ["POLITE", "FRIENDLY"],
      comment: " Helpful conversation ",
      add_favorite: true,
      add_friend: false,
    };
  assert.equal(await app.get(CallRatingsService).eligible(user.id, call), true);
  assert.equal((await send("POST", path, other, body)).statusCode, 404);
  assert.equal((await send("POST", path, target, body)).statusCode, 403);
  const saved = await send("POST", path, user, body);
  assert.equal(saved.statusCode, 204, saved.body);
  assert.equal(
    await app.get(CallRatingsService).eligible(user.id, call),
    false,
  );
  assert.equal(
    (await send("DELETE", `/hosts/${target.id}/favorite`, user)).statusCode,
    204,
  );
  assert.equal(
    (await send("POST", path, user, { ...body, tags: ["FRIENDLY", "POLITE"] }))
      .statusCode,
    204,
  );
  const rows = (
    await owner.query(
      "SELECT stars,comment FROM call_ratings WHERE call_id=$1",
      [call],
    )
  ).rows;
  assert.deepEqual(rows, [{ stars: 4, comment: "Helpful conversation" }]);
  const profile = await get(`/hosts/${target.id}`, user);
  assert.equal(profile.json().rating, 4);
  assert.equal(profile.json().review_count, 1);
  assert.equal(profile.json().favorite, false);
  assert.equal(
    (await send("POST", path, user, { ...body, stars: 5 })).statusCode,
    409,
  );
});

test("rating validation excludes short non-billable and unknown calls without persisting a review", async () => {
  const user = await account(),
    target = await host(),
    short = await endedCall(user, target, 29),
    free = await endedCall(user, target, 90, false);
  for (const body of [
    { stars: 0 },
    { stars: 6 },
    { stars: 1.5 },
    { stars: 3, tags: ["UNKNOWN"] },
    { stars: 3, comment: "x".repeat(501) },
  ])
    assert.equal(
      (await send("POST", `/calls/${short}/rating`, user, body)).statusCode,
      422,
    );
  for (const id of [short, free]) {
    const response = await send("POST", `/calls/${id}/rating`, user, {
      stars: 3,
    });
    assert.equal(response.statusCode, 409, response.body);
    assert.equal(response.json().error.code, "CALL_RATING_INELIGIBLE");
  }
  const unavailable = await send("POST", `/calls/${short}/rating`, user, {
    stars: 3,
    add_friend: true,
  });
  assert.equal(unavailable.statusCode, 409);
  assert.equal(unavailable.json().error.code, "FRIENDS_UNAVAILABLE");
  assert.equal(
    (await send("POST", `/calls/${randomUUID()}/rating`, user, { stars: 3 }))
      .statusCode,
    404,
  );
  assert.equal(
    (
      await owner.query(
        "SELECT count(*)::int n FROM call_ratings WHERE rater_id=$1",
        [user.id],
      )
    ).rows[0].n,
    0,
  );
});

test("warning acknowledgement enforces ownership, oldest ordering and an explicit recovery path", async () => {
  const user = await account(),
    other = await account(),
    target = await host();
  const first = await warning(user, target),
    second = await warning(user, target);
  const ordered = (
    await owner.query(
      "SELECT id FROM account_strikes WHERE account_id=$1 ORDER BY issued_at,id",
      [user.id],
    )
  ).rows.map((row) => row.id);
  assert.equal(
    (await get("/strikes/pending", user)).json().strike.id,
    ordered[0],
  );
  const blocked = await get("/home", user);
  assert.equal(blocked.statusCode, 403);
  assert.equal(blocked.json().error.code, "STRIKE_ACK_REQUIRED");
  for (const path of [
    "/help/articles",
    "/safety",
    "/app-info",
    "/auth/session",
    "/notices",
  ])
    assert.equal((await get(path, user)).statusCode, 200, path);
  const ended = await send("POST", `/calls/${first.call_id}/end`, user, {
    reason: "HUNG_UP",
  });
  assert.notEqual(ended.json().error?.code, "STRIKE_ACK_REQUIRED", ended.body);
  assert.equal(
    (await send("POST", `/strikes/${first.id}/ack`, other, {})).statusCode,
    404,
  );
  const firstAck = await send("POST", `/strikes/${ordered[0]}/ack`, user, {});
  assert.equal(firstAck.statusCode, 200, firstAck.body);
  assert.equal(firstAck.json().session.strike_pending, true);
  assert.equal(
    (await get("/strikes/pending", user)).json().strike.id,
    ordered[1],
  );
  const cleared = await send("POST", `/strikes/${ordered[1]}/ack`, user, {});
  assert.equal(cleared.statusCode, 200, cleared.body);
  assert.equal(cleared.json().session.strike_pending, false);
  const repeated = await send("POST", `/strikes/${second.id}/ack`, user, {});
  assert.equal(repeated.statusCode, 200, repeated.body);
  assert.equal(repeated.json().session.strike_pending, false);
  assert.equal((await get("/strikes/pending", user)).json().strike, null);
  assert.equal((await get("/home", user)).statusCode, 200);
  const warned = await account();
  await warning(warned, target);
  assert.equal(
    (
      await send("POST", "/auth/logout", warned, {
        refresh_token: warned.refresh,
      })
    ).statusCode,
    204,
  );
});

test("warning issue retry reversal and expiry preserve immutable audit and account restrictions", async () => {
  const user = await account(),
    target = await host(),
    call = await endedCall(user, target, 0, false);
  const input = {
    accountId: user.id,
    callId: call,
    violation: "FRAUD",
    expiresAt: new Date(Date.now() + 86_400_000),
    actor: "integration-reviewer",
    operationId: randomUUID(),
    reason: "Reviewed fixture",
  };
  const issued = await issueWarning(owner, input);
  assert.equal((await issueWarning(owner, input)).id, issued.id);
  await assert.rejects(
    issueWarning(owner, { ...input, reason: "Changed decision" }),
    (error: Error) => error.message.includes("STRIKE_OPERATION_CONFLICT"),
  );
  const reverse = {
    strikeId: issued.id,
    actor: "appeal-reviewer",
    reason: "Evidence overturned",
  };
  await reverseWarning(owner, reverse);
  await reverseWarning(owner, reverse);
  assert.equal((await get("/strikes/pending", user)).json().strike, null);
  assert.deepEqual(
    (
      await owner.query(
        "SELECT action FROM safety_action_events WHERE strike_id=$1 ORDER BY created_at,id",
        [issued.id],
      )
    ).rows.map((row) => row.action),
    ["ISSUED", "REVERSED"],
  );
  const expired = await warning(user, target);
  await owner.query(
    "UPDATE account_strikes SET issued_at=clock_timestamp()-interval '2 days',expires_at=clock_timestamp()-interval '1 day' WHERE id=$1",
    [expired.id],
  );
  assert.equal((await get("/strikes/pending", user)).json().strike, null);
  assert.equal(
    (await get("/auth/session", user)).json().session.strike_pending,
    false,
  );
  await app.get(StrikesService).expire();
  assert.equal(
    (
      await owner.query("SELECT strike_pending FROM users WHERE id=$1", [
        user.id,
      ])
    ).rows[0].strike_pending,
    false,
  );
  await owner.query(
    "UPDATE users SET status='BANNED',restriction=$2::jsonb WHERE id=$1",
    [user.id, JSON.stringify({ reason: "fixture restriction" })],
  );
  const repeated = await send("POST", `/strikes/${issued.id}/ack`, user, {});
  assert.equal(repeated.statusCode, 200, repeated.body);
  assert.equal(repeated.json().session.status, "BANNED");
  assert.equal((await get("/home", user)).statusCode, 403);
});

test("runtime credentials cannot issue warnings or mutate safety evidence", async () => {
  const user = await account(),
    target = await host(),
    issued = await warning(user, target);
  const runtime = new Pool({ connectionString: process.env.DATABASE_URL });
  try {
    await assert.rejects(
      issueWarning(runtime, {
        accountId: user.id,
        callId: issued.call_id,
        violation: "FRAUD",
        expiresAt: new Date(Date.now() + 86_400_000),
        actor: "forged",
        operationId: randomUUID(),
        reason: "forged",
      }),
      /ADMIN_ROLE_REQUIRED/,
    );
    for (const sql of [
      "UPDATE account_strikes SET acknowledged_at=now()",
      "DELETE FROM safety_action_events",
      "INSERT INTO safety_action_events(strike_id,actor,action,reason) VALUES($1,'forged','ISSUED','forged')",
    ])
      await assert.rejects(
        runtime.query(sql, sql.includes("$1") ? [issued.id] : []),
        (error: { code?: string }) => error.code === "42501",
      );
  } finally {
    await runtime.end();
  }
});

test("verification and recharge notices share the source transaction and deduplicate repeated outcomes", async () => {
  const user = await account(),
    target = await host();
  const connection = await owner.connect();
  try {
    await connection.query("BEGIN");
    await connection.query(
      "UPDATE host_verifications SET status='REJECTED',reason_code='POOR_LIGHTING' WHERE id=$1",
      [target.verification],
    );
    await connection.query("ROLLBACK");
  } finally {
    connection.release();
  }
  assert.equal((await get("/notices", target)).json().items.length, 0);
  await owner.query(
    "UPDATE host_verifications SET status='REJECTED',reason_code='POOR_LIGHTING' WHERE id=$1",
    [target.verification],
  );
  await owner.query(
    "UPDATE host_verifications SET status='APPROVED',reason_code=NULL WHERE id=$1",
    [target.verification],
  );
  await owner.query(
    "UPDATE host_verifications SET status='APPROVED' WHERE id=$1",
    [target.verification],
  );
  const verificationNotices = (await get("/notices", target)).json().items;
  assert.equal(verificationNotices.length, 2);
  assert(
    verificationNotices.every(
      (row: { kind: string }) => row.kind === "VERIFICATION",
    ),
  );
  const bundle = (
    await owner.query(
      "SELECT * FROM wallet_bundles ORDER BY sort_order LIMIT 1",
    )
  ).rows[0];
  assert(bundle, "Migrated wallet catalogue fixture required");
  const order = randomUUID();
  await owner.query(
    `INSERT INTO wallet_purchase_orders(id,user_id,pricing_version_id,bundle_id,idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,state)
    VALUES($1,$2,$3,$4,$5,'fixture',$6,$7,'INR',$8,'PENDING')`,
    [
      order,
      user.id,
      bundle.pricing_version_id,
      bundle.id,
      randomUUID(),
      bundle.amount_paise,
      bundle.credited_subunits,
      bundle.name,
    ],
  );
  const source = await owner.connect();
  try {
    await source.query("BEGIN");
    await source.query(
      "UPDATE wallet_purchase_orders SET state='SUCCEEDED' WHERE id=$1",
      [order],
    );
    await source.query("ROLLBACK");
  } finally {
    source.release();
  }
  assert.equal((await get("/notices", user)).json().items.length, 0);
  await owner.query(
    "UPDATE wallet_purchase_orders SET state='SUCCEEDED' WHERE id=$1",
    [order],
  );
  await owner.query(
    "UPDATE wallet_purchase_orders SET state='SUCCEEDED' WHERE id=$1",
    [order],
  );
  const recharge = (await get("/notices", user)).json().items;
  assert.equal(recharge.length, 1);
  assert.equal(recharge[0].kind, "RECHARGE");
  assert.match(recharge[0].title, /confirmed/);
  assert.equal((await get("/notices", await account())).json().items.length, 0);
});

test("notice pagination is stable for timestamp ties and rejects another account cursor", async () => {
  const user = await account(),
    other = await account();
  await owner.query(
    `INSERT INTO system_notices(account_id,event_key,kind,template,created_at)
    SELECT $1,'page:'||i,'SAFETY','SAFETY_WARNING','2026-01-01T00:00:00Z' FROM generate_series(1,31) i`,
    [user.id],
  );
  const first = (await get("/notices", user)).json();
  assert.equal(first.items.length, 30);
  assert(first.next_cursor);
  const next = (await get("/notices?cursor=" + first.next_cursor, user)).json();
  assert.equal(next.items.length, 1);
  assert.equal(next.next_cursor, null);
  assert.equal(
    new Set([...first.items, ...next.items].map((row) => row.id)).size,
    31,
  );
  assert.equal(
    (await get("/notices?cursor=" + first.next_cursor, other)).statusCode,
    422,
  );
  assert.equal(
    (await get("/notices?cursor=not-a-cursor", user)).statusCode,
    422,
  );
});

test("a warning gates realtime admission without ending an already active unrelated call", async () => {
  const caller = await account(),
    target = await host();
  const source = await endedCall(caller, target, 30, false),
    active = await endedCall(caller, target, 30, false);
  await owner.query(
    "UPDATE call_sessions SET state='ACTIVE',ended_at=NULL,end_reason=NULL,connected_at=clock_timestamp() WHERE id=$1",
    [active],
  );
  await issueWarning(owner, {
    accountId: caller.id,
    callId: source,
    violation: "HARASSMENT",
    actor: "integration-reviewer",
    operationId: randomUUID(),
    expiresAt: new Date(Date.now() + 86400000),
    reason: "Confirmed historical violation",
  });
  const repository = app.get(PrismaCallsRepository),
    original = await repository.find(active);
  assert(original);
  assert.equal((await repository.reconcile(original, true)).state, "ACTIVE");
  const calls = app.get(CallsService),
    enabled = calls.enabled;
  // This suite leaves RTC admission disabled. Enable only this existing synthetic call's recovery;
  // room_ready remains false, so the test performs no provider I/O.
  calls.enabled = () => true;
  try {
    const heartbeat = await send(
      "POST",
      `/calls/${active}/media-state`,
      caller,
      { ready: true, video_ready: false },
    );
    assert.equal(heartbeat.statusCode, 200, heartbeat.body);
    assert.equal(heartbeat.json().call.status, "ACTIVE");
  } finally {
    calls.enabled = enabled;
  }
  assert.equal(
    (await get("/home", caller)).json().error.code,
    "STRIKE_ACK_REQUIRED",
  );
  const [user] = await db.$queryRaw<
    import("../src/modules/auth/index.js").UserRecord[]
  >`SELECT * FROM users WHERE id=${caller.id}::uuid`;
  const chat = app.get(ChatService);
  await assert.rejects(chat.admitCurrent(user), {
    code: "STRIKE_ACK_REQUIRED",
  });
  await owner.query(
    "UPDATE account_strikes SET issued_at=clock_timestamp()-interval '2 days',expires_at=clock_timestamp()-interval '1 day' WHERE account_id=$1",
    [caller.id],
  );
  // Stale cached strike_pending cannot block after expiry; only the unrelated feature gate remains.
  await assert.rejects(chat.admitCurrent(user), { code: "CHAT_UNAVAILABLE" });
  assert.equal(
    (await repository.reconcile((await repository.find(active))!, true)).state,
    "ACTIVE",
  );
});

test("warnings preserve authorized report-and-block recovery without allowing new interactions", async () => {
  const user = await account(),
    target = await host(),
    notice = await warning(user, target);
  const resolved = await get(
    `/reports/target?context=CALL&id=${notice.call_id}`,
    user,
  );
  assert.equal(resolved.statusCode, 200, resolved.body);
  assert.equal(resolved.json().target.id, target.id);
  const reported = await send(
    "POST",
    "/reports",
    user,
    {
      target_id: target.id,
      reason: "HARASSMENT",
      context: { kind: "CALL", id: notice.call_id },
    },
    { "idempotency-key": randomUUID() },
  );
  assert.equal(reported.statusCode, 200, reported.body);
  assert.equal(
    (await send("POST", "/blocks", user, { user_id: target.id })).statusCode,
    200,
  );
  assert.equal((await get("/blocks", user)).statusCode, 200);
  assert.equal(
    (await get("/home", user)).json().error.code,
    "STRIKE_ACK_REQUIRED",
  );
});

test("generated warning schema accepts the empty state and validates an actual warning", async () => {
  const ajv = new Ajv2020({ strict: false, allErrors: true });
  (addFormats as unknown as (a: Ajv2020) => void)(ajv);
  ajv.addSchema(openapi(app), "warning-contract");
  const validate = ajv.getSchema(
    "warning-contract#/components/schemas/PendingResponse",
  )!;
  assert(validate({ strike: null }), JSON.stringify(validate.errors));
  const caller = await account(),
    target = await host(),
    callId = await endedCall(caller, target);
  await issueWarning(owner, {
    accountId: caller.id,
    callId,
    violation: "FRAUD",
    actor: "integration-reviewer",
    operationId: randomUUID(),
    expiresAt: new Date(Date.now() + 86400000),
    reason: "Contract fixture",
  });
  const result = await get("/strikes/pending", caller);
  assert.equal(result.statusCode, 200, result.body);
  assert(validate(result.json()), JSON.stringify(validate.errors));
  assert.equal(validate({ strike: { id: "malformed" } }), false);
});

test("acknowledgement preserves a newly published legal consent gate", async () => {
  const caller = await account(),
    target = await host(),
    notice = await warning(caller, target),
    document = randomUUID();
  await owner.query("BEGIN");
  try {
    await owner.query(
      "INSERT INTO legal_documents(id,type,version,effective_date) VALUES($1,'terms',$2,(now() AT TIME ZONE 'UTC')::date)",
      [document, "warning-consent-" + randomUUID()],
    );
    await owner.query(
      "INSERT INTO legal_document_translations(document_id,locale,title,body) VALUES($1,'en','Updated test terms',$2::jsonb)",
      [
        document,
        JSON.stringify([
          { type: "paragraph", text: "Updated legal consent fixture" },
        ]),
      ],
    );
    await owner.query(
      "UPDATE legal_documents SET published_at=now() WHERE id=$1",
      [document],
    );
    await owner.query("COMMIT");
  } catch (error) {
    await owner.query("ROLLBACK");
    throw error;
  }
  const result = await send("POST", `/strikes/${notice.id}/ack`, caller);
  assert.equal(result.statusCode, 200, result.body);
  assert.equal(result.json().session.strike_pending, false);
  assert.equal(result.json().session.legal_acceptance_required, true);
  const home = await get("/home", caller);
  assert.equal(home.statusCode, 403, home.body);
  assert.equal(home.json().error.code, "LEGAL_ACCEPTANCE_REQUIRED");
});
