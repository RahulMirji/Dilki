/** Disposable real-HTTP backend for browser acceptance. Never mounted by the product API. */
import "reflect-metadata";
import assert from "node:assert/strict";
import {
  createHash,
  generateKeyPairSync,
  randomBytes,
  randomUUID,
  timingSafeEqual,
} from "node:crypto";
import { execFileSync } from "node:child_process";
import {
  createServer,
  type IncomingMessage,
  type ServerResponse,
} from "node:http";
import { readFile, writeFile, mkdir, mkdtemp, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { resolve } from "node:path";
import { config, parse } from "dotenv";
import { Pool } from "pg";
import sharp from "sharp";
import type { NestFastifyApplication } from "@nestjs/platform-fastify";
import { createApp } from "../src/bootstrap.js";
import { backendRoot } from "../src/platform/config/environment.js";
import { Database } from "../src/platform/database/prisma.service.js";
import { ValkeyClient } from "../src/platform/cache/valkey.client.js";
import { OtpProvider } from "../src/modules/auth/application/ports.js";
import { FakeOtpProvider } from "../src/modules/auth/infrastructure/fake-otp.provider.js";
import { OtpPolicy } from "../src/modules/auth/domain/otp-policy.js";
import { AdminEmail } from "../src/modules/admin-access/infrastructure/admin-email.js";
import { grantAdminDatabase, saveAdmin } from "../scripts/manage-admin.js";
import { seedLegalSamples } from "../scripts/seed-legal-samples.js";
import { FinancialKycService } from "../src/modules/payouts/application/financial-kyc.service.js";
import { FinancialAdminService } from "../src/modules/payouts/application/financial-admin.service.js";
import { WithdrawalsService } from "../src/modules/payouts/application/withdrawals.service.js";
import { RazorpayXGateway } from "../src/modules/payouts/infrastructure/razorpayx-gateway.js";
import { AvatarUploadsService } from "../src/modules/uploads/application/avatar-uploads.service.js";
import { ProcessMediaJob } from "../src/modules/uploads/jobs/process-media.job.js";
import { MediaScanner } from "../src/modules/uploads/infrastructure/media-scanner.js";
import { MediaConfig } from "../src/modules/uploads/infrastructure/media-config.js";
import { StorageProvider } from "../src/modules/uploads/infrastructure/storage.provider.js";
import { openapi } from "../src/platform/openapi/openapi.js";

type Mobile = {
  id: string;
  phone: string;
  device: string;
  session: string;
  headers: Record<string, string>;
};
const capabilities = [
  "users_read",
  "users_manage",
  "users_delete",
  "kyc_review",
  "payout_review",
  "finance_read",
  "pricing_write",
] as const;

async function main() {
  const outputFile = process.env.ADMIN_BROWSER_FIXTURE_FILE;
  if (!outputFile) throw new Error("ADMIN_BROWSER_FIXTURE_FILE is required");
  config({ path: resolve(backendRoot, ".env"), quiet: true });
  const defaults = parse(await readFile(resolve(backendRoot, ".env.example")));
  for (const [key, value] of Object.entries(defaults))
    process.env[key] ??= value;
  for (const key of ["MIGRATE_DATABASE_URL", "DATABASE_URL", "REDIS_URL"])
    assert(
      process.env[key],
      `Missing disposable-test cluster connection: ${key}`,
    );
  const parentUrl = new URL(process.env.MIGRATE_DATABASE_URL!);
  const runtimeUrl = new URL(process.env.DATABASE_URL!);
  assert.equal(runtimeUrl.hostname, parentUrl.hostname);
  assert.equal(runtimeUrl.port, parentUrl.port);
  assert.equal(decodeURIComponent(runtimeUrl.username), "dilki_app");
  const name = `dilki_admin_browser_${process.pid}_${randomBytes(4).toString("hex")}`;
  assert(/^dilki_admin_browser_[a-z0-9_]+$/.test(name));
  const directory = await mkdtemp(resolve(tmpdir(), "dilki-admin-browser-"));
  const namespace = `admin-browser-${randomUUID()}:`;
  const key = randomBytes(32).toString("hex");
  const admin = {
    email: "admin@example.test",
    password: "A long browser-only password 42!",
  };
  const readOnlyAdmin = {
    email: "reader@example.test",
    password: "A long read-only password 42!",
  };
  const ids = {
    user: randomUUID(),
    host: randomUUID(),
    kycAccount: randomUUID(),
    kycDocument: "",
    banned: randomUUID(),
    suspended: randomUUID(),
    deleting: randomUUID(),
    completedHost: randomUUID(),
    withdrawal: "",
    completedWithdrawal: "",
    verification: "",
    endedCall: randomUUID(),
  };
  const accountIds: string[] = [
    ids.user,
    ids.host,
    ids.kycAccount,
    ids.banned,
    ids.suspended,
    ids.deleting,
    ids.completedHost,
  ];
  const parent = new Pool({ connectionString: parentUrl.toString(), max: 1 });
  let owner: Pool | undefined,
    app: NestFastifyApplication | undefined,
    redis: ValkeyClient | undefined;
  let reviewerRole = "",
    createdRole = false,
    createdDatabase = false,
    stopping = false;
  let internalToken = "",
    adminId = "",
    apiUrl = "",
    controlUrl = "";
  const outbox = new Map<string, string>();
  const mobiles = new Map<string, Mobile>();
  const phoneById = new Map<string, string>(
    accountIds.map((id, i) => [id, `+91670000000${i}`]),
  );
  const control = createServer(
    (request, reply) => void controlRequest(request, reply),
  );

  async function json(reply: ServerResponse, status: number, value: unknown) {
    reply.writeHead(status, {
      "Content-Type": "application/json",
      "Cache-Control": "no-store",
    });
    reply.end(JSON.stringify(value));
  }
  async function body(
    request: IncomingMessage,
  ): Promise<Record<string, unknown>> {
    const chunks: Buffer[] = [];
    let size = 0;
    for await (const chunk of request) {
      const bytes = Buffer.from(chunk);
      size += bytes.length;
      if (size > 64 * 1024) throw new Error("Fixture control body too large");
      chunks.push(bytes);
    }
    return chunks.length ? JSON.parse(Buffer.concat(chunks).toString()) : {};
  }
  function authenticated(request: IncomingMessage) {
    const supplied = request.headers["x-fixture-key"];
    return (
      typeof supplied === "string" &&
      supplied.length === key.length &&
      timingSafeEqual(Buffer.from(key), Buffer.from(supplied))
    );
  }
  async function send(
    method: "GET" | "POST",
    path: string,
    mobile: Mobile,
    payload?: object,
    extra: Record<string, string> = {},
  ) {
    const response = await app!.inject({
      method,
      url: "/v1" + path,
      headers: { ...mobile.headers, ...extra },
      ...(payload ? { payload } : {}),
    });
    assert(
      response.statusCode >= 200 && response.statusCode < 300,
      `${path}: ${response.statusCode} ${response.body}`,
    );
    return response.json();
  }
  async function adminCall(path: string, payload: object) {
    const response = await app!.inject({
      method: "POST",
      url: "/admin/v1" + path,
      headers: { authorization: "Bearer " + internalToken },
      payload,
    });
    assert(
      response.statusCode >= 200 && response.statusCode < 300,
      `${path}: ${response.statusCode} ${response.body}`,
    );
    return response.json();
  }
  async function loginMobile(id: string) {
    const phone = phoneById.get(id)!,
      device = randomUUID();
    const headers = { "x-device-id": device, "x-app-version": "1.0.0+1" };
    const sent = await app!.inject({
      method: "POST",
      url: "/v1/auth/otp/send",
      headers,
      payload: { phone },
    });
    assert.equal(sent.statusCode, 200, sent.body);
    const fake = app!.get<FakeOtpProvider>(OtpProvider);
    const code = fake.outbox.findLast((item) => item.phone === phone)!.code;
    const response = await app!.inject({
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
    const session = (
      await owner!.query(
        "SELECT id FROM sessions WHERE user_id=$1 AND device_id=$2 AND revoked_at IS NULL",
        [id, device],
      )
    ).rows[0].id;
    await owner!.query(
      "INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash) SELECT $1,id,$2,repeat('0',64) FROM legal_documents WHERE type IN('terms','privacy','host_terms')",
      [id, device],
    );
    const mobile = {
      id,
      phone,
      device,
      session,
      headers: {
        ...headers,
        authorization: "Bearer " + response.json().access_token,
      },
    };
    mobiles.set(id, mobile);
    return mobile;
  }
  async function proof(
    mobile: Mobile,
    purpose: "WITHDRAWAL" | "PAYOUT_METHOD_CHANGE",
    intent: string,
  ) {
    const { phone_hash: phoneHash } = (
      await owner!.query("SELECT phone_hash FROM users WHERE id=$1", [
        mobile.id,
      ])
    ).rows[0];
    await redis!.redis.del(namespace + "otp:cooldown:" + phoneHash);
    const sent = await send("POST", "/auth/step-up/send", mobile, {
      purpose,
      intent_id: intent,
    });
    const code = app!.get<FakeOtpProvider>(OtpProvider).outbox.at(-1)!.code;
    const verified = await send("POST", "/auth/step-up/verify", mobile, {
      purpose,
      intent_id: intent,
      challenge_id: sent.challenge.challenge_id,
      code,
    });
    return verified.step_up_token as string;
  }
  async function beneficiary(mobile: Mobile) {
    const requestKey = randomUUID();
    const intent = await send("POST", "/host/payout-method/intents", mobile, {
      type: "BANK",
      holder_name: "Synthetic Test Host",
      pan: "ABCDE1234F",
      account_number: "123456789012",
      ifsc: "HDFC0000001",
      expected_version: 0,
      request_key: requestKey,
    });
    const token = await proof(mobile, "PAYOUT_METHOD_CHANGE", intent.intent_id);
    await send(
      "POST",
      "/host/payout-method",
      mobile,
      { intent_id: intent.intent_id },
      { "idempotency-key": requestKey, "x-step-up-token": token },
    );
    await app!.get(FinancialKycService).provision();
    return (await send("GET", "/host/payout-method", mobile)).method;
  }
  async function fund(mobile: Mobile) {
    const method = await beneficiary(mobile);
    await owner!.query(
      "UPDATE host_financial_kyc SET status='VERIFIED',reviewed_at=clock_timestamp() WHERE account_id=$1",
      [mobile.id],
    );
    await owner!.query(
      "UPDATE host_payout_methods SET verification='MANUAL_TEST' WHERE account_id=$1",
      [mobile.id],
    );
    const client = await owner!.connect();
    try {
      await client.query("BEGIN");
      const earnings = (
        await client.query(
          "INSERT INTO ledger_accounts(owner_id,realm,kind,unit,balance) VALUES($1,'TEST','EARNINGS','INR_PAISE',100000) RETURNING id",
          [mobile.id],
        )
      ).rows[0];
      await client.query(
        "INSERT INTO ledger_accounts(platform_key,realm,kind,unit) VALUES('browser-fixture-income','TEST','CLEARING','INR_PAISE') ON CONFLICT DO NOTHING",
      );
      const clearing = (
        await client.query(
          "SELECT id FROM ledger_accounts WHERE platform_key='browser-fixture-income'",
        )
      ).rows[0];
      const journal = (
        await client.query(
          "INSERT INTO ledger_journals(operation_key,realm,unit,source,source_id) VALUES($1,'TEST','INR_PAISE','TEST_EARNING',$2) RETURNING id",
          [randomUUID(), mobile.id],
        )
      ).rows[0];
      await client.query(
        "INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES($1,$2,100000),($1,$3,-100000)",
        [journal.id, earnings.id, clearing.id],
      );
      await client.query("COMMIT");
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
    return method;
  }
  async function withdrawal(mobile: Mobile) {
    const method = await fund(mobile);
    const quoted = await send("POST", "/host/withdrawals/quote", mobile, {
      amount_paise: 10000,
      currency: "INR",
      payout_method_id: method.id,
      payout_method_version: method.version,
    });
    const requestKey = randomUUID();
    const intent = await send("POST", "/host/withdrawals/intents", mobile, {
      quote_id: quoted.quote.id,
      request_key: requestKey,
    });
    const token = await proof(mobile, "WITHDRAWAL", intent.intent_id);
    const accepted = await send(
      "POST",
      "/host/withdrawals",
      mobile,
      { quote_id: quoted.quote.id },
      { "idempotency-key": requestKey, "x-step-up-token": token },
    );
    return accepted.withdrawal.id as string;
  }
  async function publishMetadata() {
    const users = (
      await owner!.query(
        "SELECT id,public_id,nickname,status FROM users ORDER BY public_id",
      )
    ).rows;
    await writeFile(
      outputFile!,
      JSON.stringify(
        {
          api_url: apiUrl,
          control_url: controlUrl,
          control_key: key,
          admin,
          readOnlyAdmin,
          ids,
          users,
        },
        null,
        2,
      ),
      { mode: 0o600 },
    );
  }
  async function reset() {
    assert.equal(
      (await owner!.query("SELECT current_database() n")).rows[0].n,
      name,
    );
    // Only this randomly named disposable database is ever reset.
    await owner!.query(
      "TRUNCATE users,admin_sessions,admin_auth_events,payout_audit_events,ledger_journals,system_notices,underage_blocks RESTART IDENTITY CASCADE",
    );
    const keys = await redis!.redis.keys(namespace + "*");
    if (keys.length) await redis!.redis.del(...keys);
    mobiles.clear();
    outbox.clear();
    await owner!.query(
      "UPDATE admins SET active=true,finance_read=true,pricing_write=true,kyc_review=true,payout_review=true,users_read=true,users_manage=true,users_delete=true WHERE id=$1",
      [adminId],
    );
    await owner!.query(
      "UPDATE admins SET active=true,finance_read=false,pricing_write=false,kyc_review=false,payout_review=false,users_read=true,users_manage=false,users_delete=false WHERE email=$1",
      [readOnlyAdmin.email],
    );
    internalToken = randomBytes(32).toString("base64url");
    await owner!.query(
      "INSERT INTO admin_sessions(id,admin_id,auth_version,token_hash,expires_at) SELECT $1,id,auth_version,$2,clock_timestamp()+interval '1 hour' FROM admins WHERE id=$3",
      [
        randomUUID(),
        createHash("sha256").update(internalToken).digest("hex"),
        adminId,
      ],
    );
    const policy = new OtpPolicy({
      otp: process.env.OTP_HMAC_KEY!,
      phone: process.env.PHONE_HASH_KEY!,
      ip: process.env.IP_HASH_KEY!,
    });
    const hostIds = new Set<string>([
      ids.host,
      ids.kycAccount,
      ids.completedHost,
    ]);
    const labels = [
      "Browser User",
      "Browser Host",
      "KYC Applicant",
      "Banned Account",
      "Suspended Account",
      "Deletion Account",
      "Completed Host",
    ];
    const video = await readFile(resolve(directory, "fixture.mp4"));
    for (let index = 0; index < accountIds.length; index++) {
      const id = accountIds[index],
        host = hostIds.has(id),
        phone = phoneById.get(id)!;
      await owner!.query(
        `INSERT INTO users(id,phone_e164,phone_hash,role,intended_role,gender,nickname,onboarding_step,date_of_birth,state,languages,profile_completed_at,legal_acceptance_required,avatar_preset_id)
        VALUES($1,$2,$3,$4,$4,$5,$6,'DONE','1998-01-01','KA',ARRAY['en','kn'],clock_timestamp(),false,$7)`,
        [
          id,
          phone,
          policy.hashPhone(phone),
          host ? "HOST" : "USER",
          host ? "FEMALE" : "MALE",
          labels[index],
          host ? "v1-female-01" : "v1-male-01",
        ],
      );
      if (host) {
        const asset = randomUUID(),
          challenge = randomUUID(),
          verification = randomUUID();
        const digest = createHash("sha256").update(video).digest("hex");
        await owner!.query(
          "INSERT INTO host_profiles(user_id,languages,languages_confirmed_at,activated_at,video_enabled) VALUES($1,ARRAY['en','kn'],clock_timestamp(),clock_timestamp(),true)",
          [id],
        );
        await owner!.query(
          `INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,object_key,byte_size,sha256)
          VALUES($1,$2,'HOST_VERIFICATION_VIDEO','APPROVED','video/mp4',$3,$4,$5,$6,$3,$4)`,
          [
            asset,
            id,
            video.length,
            digest,
            `quarantine/${asset}.bin`,
            `verification-videos/${asset}.mp4`,
          ],
        );
        await owner!.query(
          "INSERT INTO host_verification_challenges(id,user_id,language,sentences,expires_at) VALUES($1,$2,'en',ARRAY['Synthetic browser fixture','Not a real application','My sample code is 1234'],clock_timestamp()+interval '1 hour')",
          [challenge, id],
        );
        await owner!.query(
          "INSERT INTO host_verifications(id,user_id,asset_id,challenge_id,status,decided_at,reviewer_id) VALUES($1,$2,$3,$4,'APPROVED',clock_timestamp(),'browser-fixture')",
          [verification, id, asset, challenge],
        );
        await app!
          .get(StorageProvider)
          .putLocal(`verification-videos/${asset}.mp4`, video);
        if (id === ids.host) ids.verification = verification;
      }
    }
    const ordinary = await loginMobile(ids.user);
    const host = await loginMobile(ids.host),
      applicant = await loginMobile(ids.kycAccount),
      completed = await loginMobile(ids.completedHost);
    void ordinary;
    await owner!.query(
      `INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,idempotency_key,room_name,state,ring_expires_at,connected_at,ended_at,end_reason)
       VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,'ENDED',clock_timestamp(),clock_timestamp()-interval '20 seconds',clock_timestamp(),'HUNG_UP')`,
      [
        ids.endedCall,
        ordinary.id,
        host.id,
        ordinary.session,
        host.session,
        ordinary.device,
        host.device,
        randomUUID(),
        `browser-fixture-${ids.endedCall}`,
      ],
    );
    await beneficiary(applicant);
    const bytes = await sharp({
      create: { width: 800, height: 500, channels: 3, background: "#ede9fa" },
    })
      .composite([
        {
          input: Buffer.from(
            '<svg width="800" height="500"><text x="55" y="150" font-size="30">SYNTHETIC TEST DOCUMENT</text><text x="55" y="225" font-size="26">Not a real identity document</text></svg>',
          ),
        },
      ])
      .jpeg()
      .toBuffer();
    const ticket = await app!.get(AvatarUploadsService).sign(
      applicant.id,
      applicant.session,
      {
        deviceId: applicant.device,
        ip: "127.0.0.1",
        appVersion: "1.0.0+1",
        locale: "en",
      },
      {
        purpose: "KYC_DOCUMENT",
        content_type: "image/jpeg",
        size_bytes: bytes.length,
        sha256: createHash("sha256").update(bytes).digest("hex"),
      },
    );
    await app!
      .get(StorageProvider)
      .putLocal(`quarantine/${ticket.upload_id}.bin`, bytes);
    await send("POST", `/uploads/${ticket.upload_id}/complete`, applicant, {});
    await new ProcessMediaJob(
      app!.get(Database),
      app!.get(StorageProvider),
      new MediaScanner(app!.get(MediaConfig)),
    ).run();
    await send("POST", "/host/kyc/documents", applicant, {
      upload_id: ticket.upload_id,
    });
    await send("POST", "/host/kyc", applicant, { action: "SUBMIT" });
    ids.kycDocument = (
      await owner!.query(
        "SELECT id FROM host_kyc_documents WHERE account_id=$1 ORDER BY created_at DESC LIMIT 1",
        [applicant.id],
      )
    ).rows[0].id;
    ids.withdrawal = await withdrawal(host);
    await app!.get(WithdrawalsService).reconcile(ids.withdrawal);
    const pendingProvider = (
      await owner!.query(
        "SELECT provider_id FROM host_withdrawals WHERE id=$1",
        [ids.withdrawal],
      )
    ).rows[0].provider_id;
    assert(pendingProvider);
    await app!.get(RazorpayXGateway).simulate(pendingProvider, "processing");
    await app!.get(WithdrawalsService).reconcile(ids.withdrawal);
    ids.completedWithdrawal = await withdrawal(completed);
    await app!.get(WithdrawalsService).reconcile(ids.completedWithdrawal);
    const provider = (
      await owner!.query(
        "SELECT provider_id FROM host_withdrawals WHERE id=$1",
        [ids.completedWithdrawal],
      )
    ).rows[0].provider_id;
    assert(provider);
    await app!.get(RazorpayXGateway).simulate(provider, "processed");
    await app!.get(WithdrawalsService).reconcile(ids.completedWithdrawal);
    for (const [id, action] of [
      [ids.banned, "BAN"],
      [ids.suspended, "SUSPEND"],
      [ids.deleting, "SCHEDULE_DELETION"],
    ] as const) {
      const target = (
        await owner!.query(
          "SELECT public_id,admin_revision::text revision FROM users WHERE id=$1",
          [id],
        )
      ).rows[0];
      await adminCall(`/users/${id}/actions`, {
        request_key: randomUUID(),
        expected_revision: target.revision,
        action,
        private_note: "Synthetic browser fixture setup",
        reason_code: "FRAUD",
        confirmation: target.public_id,
        ...(action === "SUSPEND"
          ? { suspended_until: new Date(Date.now() + 3600_000).toISOString() }
          : {}),
      });
    }
    await publishMetadata();
  }
  async function controlRequest(
    request: IncomingMessage,
    reply: ServerResponse,
  ) {
    if (!authenticated(request)) {
      await json(reply, 403, { error: "Fixture control denied" });
      return;
    }
    try {
      const url = new URL(request.url ?? "/", "http://127.0.0.1");
      if (request.method === "GET" && url.pathname === "/__fixture/otp") {
        await json(reply, 200, {
          code: outbox.get(url.searchParams.get("email") ?? "") ?? null,
        });
        return;
      }
      if (request.method === "POST" && url.pathname === "/__fixture/reset") {
        await reset();
        await json(reply, 200, JSON.parse(await readFile(outputFile!, "utf8")));
        return;
      }
      if (request.method === "GET" && url.pathname === "/__fixture/openapi") {
        await json(reply, 200, openapi(app!));
        return;
      }
      if (
        request.method === "POST" &&
        url.pathname === "/__fixture/user-insights"
      ) {
        for (const [id, offset] of [
          [ids.host, "-1 millisecond"],
          [ids.kycAccount, "-2 days"],
          [ids.banned, "-6 days"],
          [ids.suspended, "-7 days"],
        ]) {
          await owner!.query(
            "UPDATE users SET created_at=(date_trunc('day',clock_timestamp() AT TIME ZONE 'Asia/Kolkata') AT TIME ZONE 'Asia/Kolkata')+$2::interval WHERE id=$1",
            [id, offset],
          );
        }
        for (const [account, state, amount] of [
          [ids.user, "SUCCEEDED", "10000"],
          [ids.user, "SUCCEEDED", "1"],
          [ids.user, "FAILED", "10000"],
          [ids.kycAccount, "SUCCEEDED", "14999"],
          [ids.host, "PENDING", "10000"],
        ]) {
          await owner!.query(
            `INSERT INTO wallet_purchase_orders(id,user_id,pricing_version_id,bundle_id,idempotency_key,request_hash,amount_paise,credited_subunits,currency,bundle_name,state,fulfilled_at)
            SELECT $1,$2,b.pricing_version_id,b.id,$3,'synthetic-browser-report',$4,b.credited_subunits,'INR','Browser recharge',$5,CASE WHEN $5='SUCCEEDED' THEN clock_timestamp() END FROM wallet_bundles b ORDER BY b.sort_order LIMIT 1`,
            [randomUUID(), account, randomUUID(), amount, state],
          );
        }
        await json(reply, 200, { seeded: true });
        return;
      }
      if (request.method === "GET" && url.pathname === "/__fixture/state") {
        const id = url.searchParams.get("account") ?? ids.user;
        assert(accountIds.includes(id));
        const row = (
          await owner!.query(
            "SELECT id,status,admin_revision::text revision FROM users WHERE id=$1",
            [id],
          )
        ).rows[0];
        const mobile = mobiles.get(id);
        const response = mobile
          ? await app!.inject({
              url: "/v1/auth/session",
              headers: mobile.headers,
            })
          : undefined;
        const kycResponse =
          mobile &&
          (id === ids.host || id === ids.kycAccount || id === ids.completedHost)
            ? await app!.inject({
                url: "/v1/host/kyc",
                headers: mobile.headers,
              })
            : undefined;
        const operationCount = (
          await owner!.query(
            "SELECT count(*)::integer n FROM admin_user_operations WHERE account_id=$1",
            [id],
          )
        ).rows[0].n;
        await json(reply, 200, {
          ...row,
          mobile_auth_status: response?.statusCode ?? null,
          operation_count: operationCount,
          kyc: kycResponse?.statusCode === 200 ? kycResponse.json() : null,
        });
        return;
      }
      if (
        request.method === "POST" &&
        url.pathname === "/__fixture/admin-capabilities"
      ) {
        const input = await body(request),
          email = String(input.email ?? admin.email);
        assert([admin.email, readOnlyAdmin.email].includes(email));
        const changes =
          input.capabilities && typeof input.capabilities === "object"
            ? (input.capabilities as Record<string, unknown>)
            : { [String(input.capability)]: input.value };
        for (const [column, value] of Object.entries(changes)) {
          assert(
            capabilities.includes(column as (typeof capabilities)[number]) &&
              typeof value === "boolean",
          );
          await owner!.query(`UPDATE admins SET ${column}=$2 WHERE email=$1`, [
            email,
            value,
          ]);
        }
        await json(reply, 200, { ok: true });
        return;
      }
      if (
        request.method === "POST" &&
        url.pathname === "/__fixture/kyc-revision"
      ) {
        await owner!.query(
          "UPDATE host_financial_kyc SET revision=revision+1 WHERE account_id=$1",
          [ids.kycAccount],
        );
        await json(reply, 200, { ok: true });
        return;
      }
      if (
        request.method === "POST" &&
        url.pathname === "/__fixture/reconcile-run"
      ) {
        await app!.get(FinancialAdminService).runOperations();
        await json(reply, 200, { ok: true });
        return;
      }
      await json(reply, 404, { error: "Unknown fixture control" });
    } catch {
      await json(reply, 500, { error: "Disposable fixture control failed" });
    }
  }
  async function cleanup() {
    if (stopping) return;
    stopping = true;
    await new Promise<void>((done) => control.close(() => done()));
    if (redis) {
      const keys = await redis.redis.keys(namespace + "*").catch(() => []);
      if (keys.length) await redis.redis.del(...keys).catch(() => {});
    }
    await app?.close();
    await owner?.end();
    if (createdDatabase) {
      for (let attempt = 0; attempt < 80; attempt++) {
        const { rows } = await parent.query(
          "SELECT count(*)::int n FROM pg_stat_activity WHERE datname=$1",
          [name],
        );
        if (rows[0].n === 0) break;
        await new Promise((done) => setTimeout(done, 25));
      }
      await parent.query(`DROP DATABASE "${name}"`);
    }
    if (createdRole) await parent.query(`DROP ROLE "${reviewerRole}"`);
    await parent.end();
    await rm(directory, { recursive: true, force: true });
  }
  try {
    if (process.env.CI === "true") {
      const exists = await parent.query(
        "SELECT 1 FROM pg_roles WHERE rolname='dilki_app'",
      );
      if (!exists.rowCount)
        await parent.query(
          `CREATE ROLE dilki_app LOGIN PASSWORD '${decodeURIComponent(runtimeUrl.password).replaceAll("'", "''")}'`,
        );
    }
    const configuredReviewer =
      process.env.ADMIN_TEST_DATABASE_URL || process.env.ADMIN_DATABASE_URL;
    const reviewer = new URL(configuredReviewer || parentUrl.toString());
    assert.equal(reviewer.hostname, parentUrl.hostname);
    assert.equal(reviewer.port, parentUrl.port);
    if (!configuredReviewer) {
      assert.equal(
        process.env.CI,
        "true",
        "Local browser fixtures require a dedicated restricted reviewer login",
      );
      reviewerRole = `dilki_admin_browser_${process.pid}`;
      const password = randomBytes(32).toString("hex");
      await parent.query(
        `CREATE ROLE "${reviewerRole}" LOGIN PASSWORD '${password}'`,
      );
      createdRole = true;
      reviewer.username = reviewerRole;
      reviewer.password = password;
    } else reviewerRole = decodeURIComponent(reviewer.username);
    await parent.query(`CREATE DATABASE "${name}" OWNER dilki_owner`);
    createdDatabase = true;
    const migration = new URL(parentUrl);
    migration.pathname = runtimeUrl.pathname = reviewer.pathname = "/" + name;
    owner = new Pool({ connectionString: migration.toString(), max: 3 });
    await owner.query(
      "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
    );
    const pair = generateKeyPairSync("ec", { namedCurve: "prime256v1" });
    const privateKey = resolve(directory, "private.pem"),
      publicKey = resolve(directory, "public.pem");
    await writeFile(
      privateKey,
      pair.privateKey.export({ type: "pkcs8", format: "pem" }),
      { mode: 0o600 },
    );
    await writeFile(
      publicKey,
      pair.publicKey.export({ type: "spki", format: "pem" }),
      { mode: 0o600 },
    );
    Object.assign(process.env, {
      APP_ENV: "test",
      HOST: "127.0.0.1",
      DATABASE_URL: runtimeUrl.toString(),
      MIGRATE_DATABASE_URL: migration.toString(),
      ADMIN_DATABASE_URL: reviewer.toString(),
      REDIS_KEY_PREFIX: namespace,
      OTP_PROVIDER: "fake",
      OTP_TEST_NUMBERS: "",
      APP_CHECK_MODE: "off",
      JWT_PRIVATE_KEY_PATH: privateKey,
      JWT_PUBLIC_KEY_PATH: publicKey,
      OTP_HMAC_KEY: randomBytes(32).toString("hex"),
      PHONE_HASH_KEY: randomBytes(32).toString("hex"),
      IP_HASH_KEY: randomBytes(32).toString("hex"),
      MEDIA_STORAGE_DRIVER: "local",
      MEDIA_LOCAL_ROOT: directory,
      MEDIA_SCANNER: "stub",
      MEDIA_MODERATION: "stub",
      LOCAL_VOICE_CALLS_ENABLED: "false",
      LOCAL_CHAT_ENABLED: "false",
      PAYOUTS_MODE: "simulation",
      PAYOUTS_DATA_KEY: randomBytes(32).toString("hex"),
      PAYOUTS_ACCOUNT_IDS: accountIds.join(","),
      PAYOUTS_DISPATCH_ENABLED: "true",
      WALLET_ENABLED: "true",
      WALLET_PAID_ACCOUNTS: accountIds.join(","),
      RAZORPAYX_SOURCE_ACCOUNT: "SIMULATION",
      RAZORPAYX_BANK_MODES: "IMPS,NEFT",
      RAZORPAYX_UPI_ENABLED: "false",
      RAZORPAYX_MERCHANT_ID: "acc_browserfixture",
      RAZORPAYX_WEBHOOK_SECRET: "browser-fixture-webhook-secret",
      RAZORPAY_KEY_ID: "",
      RAZORPAY_KEY_SECRET: "",
      RAZORPAYX_KEY_ID: "",
      RAZORPAYX_KEY_SECRET: "",
      OUTBOUND_DELIVERY_MODE: "capture",
      RESEND_API_KEY: "test-only",
      ADMIN_EMAIL_FROM: "Dilki Test <reviewer@example.test>",
      PUBLIC_REQUESTS_PER_IP_PER_MIN: "10000",
      PROTECTED_REQUESTS_PER_IP_PER_MIN: "10000",
      OTP_SEND_PER_IP_PER_H: "10000",
      OTP_SEND_PER_SUBNET_PER_H: "10000",
      OTP_SEND_PER_DEVICE_PER_H: "10000",
      OTP_HOURLY_SEND_CAP: "10000",
      OTP_DAILY_SEND_CAP: "10000",
    });
    execFileSync("pnpm", ["exec", "prisma", "migrate", "deploy"], {
      cwd: backendRoot,
      env: process.env,
      stdio: "pipe",
    });
    await grantAdminDatabase(owner, reviewerRole);
    await seedLegalSamples(owner, "test");
    adminId = await saveAdmin(
      owner,
      admin.email,
      "Browser Administrator",
      admin.password,
    );
    await saveAdmin(
      owner,
      readOnlyAdmin.email,
      "Read-only Reviewer",
      readOnlyAdmin.password,
    );
    await mkdir(resolve(directory, "verification-videos"), { recursive: true });
    execFileSync(
      "ffmpeg",
      [
        "-nostdin",
        "-v",
        "error",
        "-f",
        "lavfi",
        "-i",
        "color=c=lavender:s=320x240:r=10",
        "-t",
        "0.2",
        "-an",
        "-c:v",
        "libx264",
        "-pix_fmt",
        "yuv420p",
        resolve(directory, "fixture.mp4"),
      ],
      { stdio: "pipe" },
    );
    const signals = ["SIGINT", "SIGTERM"] as const;
    const priorListeners = new Map(
      signals.map((signal) => [signal, new Set(process.listeners(signal))]),
    );
    app = await createApp(false);
    // This standalone fixture must finish database/media cleanup before exiting.
    // Detach only shutdown listeners installed by this app; product startup remains unchanged.
    for (const signal of signals) {
      for (const listener of process.listeners(signal)) {
        if (!priorListeners.get(signal)!.has(listener))
          process.removeListener(signal, listener);
      }
    }
    const cache = app.get<ValkeyClient>(ValkeyClient);
    redis = cache;
    await cache.connect();
    app.get(AdminEmail).send = async (email, code) => {
      outbox.set(email, code);
    };
    await app.listen(0, "127.0.0.1");
    apiUrl = await app.getUrl();
    await new Promise<void>((done) => control.listen(0, "127.0.0.1", done));
    const address = control.address();
    assert(address && typeof address === "object");
    controlUrl = `http://127.0.0.1:${address.port}`;
    await reset();
    process.stdout.write("ADMIN_BROWSER_FIXTURE_READY\n");
    process.on("SIGTERM", () => void cleanup().then(() => process.exit(0)));
    process.on("SIGINT", () => void cleanup().then(() => process.exit(0)));
  } catch (error) {
    await cleanup();
    // Preserve actionable fixture assertions without printing connection strings or native database errors.
    if (error instanceof assert.AssertionError)
      process.stderr.write(String(error.message) + "\n");
    else {
      const message =
        error instanceof Error ? error.message : "Unknown fixture failure";
      const safe = message.replace(
        /postgres(?:ql)?:\/\/[^\s]+/g,
        "[redacted connection]",
      );
      process.stderr.write(
        `Disposable browser fixture setup failed: ${safe}\n`,
      );
    }
    process.exitCode = 1;
  }
}

if (process.argv[1]?.endsWith("/admin-browser-fixture.js")) await main();
