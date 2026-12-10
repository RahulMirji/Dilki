import {createHash, createHmac, randomBytes} from 'node:crypto';
import {grantAdminDatabase} from '../scripts/manage-admin.js';
import {AdminDatabase} from '../src/modules/admin-access/infrastructure/admin-database.js';
import sharp from 'sharp';
import {FinancialKycService} from '../src/modules/payouts/application/financial-kyc.service.js';
import {WalletService} from '../src/modules/wallet/application/wallet.service.js';
import {PayoutAccess} from '../src/modules/payouts/application/payout-access.js';
import {WithdrawalsService} from '../src/modules/payouts/application/withdrawals.service.js';
import {RazorpayXGateway, PayoutGatewayFailure} from '../src/modules/payouts/infrastructure/razorpayx-gateway.js';
import {ProcessMediaJob} from '../src/modules/uploads/jobs/process-media.job.js';
import {MediaScanner} from '../src/modules/uploads/infrastructure/media-scanner.js';
import {MediaConfig} from '../src/modules/uploads/infrastructure/media-config.js';
import {StorageProvider} from '../src/modules/uploads/infrastructure/storage.provider.js';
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
import { seedLegalSamples } from "../scripts/seed-legal-samples.js";
import { issueWarning, type WarningRecord } from '../src/modules/safety/application/admin/warnings.js';

config({ path: resolve(backendRoot, ".env"), quiet: true });
const database = `dilki_payout_test_${process.pid}`;
const namespace = `payout-test-${randomUUID()}:`;
let app: NestFastifyApplication,
  owner: Pool,
  admin: Pool,
  db: Database,
  redis: ValkeyClient;
let fake: FakeOtpProvider,
  mediaRoot: string,
  created = false;
let adminRole = '', createdAdminRole = false;
const fixtures:Account[]=[];
let nextPhone = 6500000000;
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
  // Reuse an explicitly configured restricted login against this disposable DB;
  // local migration owners deliberately cannot create new cluster roles.
  const configuredReviewer=process.env.ADMIN_TEST_DATABASE_URL || process.env.ADMIN_DATABASE_URL;
  const reviewer = configuredReviewer ? new URL(configuredReviewer) : new URL(migration);
  if (!configuredReviewer) {
    adminRole = `dilki_admin_payout_${process.pid}`;
    const secret = randomBytes(32).toString('hex');
    await admin.query(`CREATE ROLE "${adminRole}" LOGIN PASSWORD '${secret}'`);
    createdAdminRole = true;
    reviewer.username = adminRole;
    reviewer.password = secret;
  } else {
    assert.equal(reviewer.hostname,migration.hostname,'Reviewer must use the same disposable database cluster');
    assert.equal(reviewer.port,migration.port);
    adminRole = decodeURIComponent(reviewer.username);
  }
  await admin.query(`CREATE DATABASE ${database} OWNER dilki_owner`);
  created = true;
  migration.pathname = runtime.pathname = reviewer.pathname = "/" + database;
  owner = new Pool({ connectionString: migration.toString() });
  await owner.query(
    "REVOKE CREATE ON SCHEMA public FROM PUBLIC; GRANT USAGE ON SCHEMA public TO dilki_app; ALTER DEFAULT PRIVILEGES FOR ROLE dilki_owner IN SCHEMA public GRANT SELECT,INSERT,UPDATE,DELETE ON TABLES TO dilki_app",
  );
  mediaRoot = await mkdtemp(resolve(tmpdir(), "dilki-payout-media-"));
  Object.assign(process.env, {
    MIGRATE_DATABASE_URL: migration.toString(),
    DATABASE_URL: runtime.toString(),
    ADMIN_DATABASE_URL: reviewer.toString(),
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
    WALLET_ENABLED: "true",
    PAYOUTS_MODE: "simulation",
    PAYOUTS_DATA_KEY: "47".repeat(32),
    PAYOUTS_ACCOUNT_IDS: "",
    PAYOUTS_DISPATCH_ENABLED: "true",
    RAZORPAYX_UPI_ENABLED: "false",
    RAZORPAYX_WEBHOOK_SECRET: "fixture-payout-webhook-secret",
    RAZORPAYX_MERCHANT_ID: "acc_fixturemerchant",
    RAZORPAYX_SOURCE_ACCOUNT: "SIMULATION",
    RAZORPAYX_BANK_MODES: "IMPS,NEFT",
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
  await grantAdminDatabase(owner, adminRole);
  app = await createApp(false);
  db = app.get(Database);
  redis = app.get(ValkeyClient);
  fake = app.get(OtpProvider);
  await redis.connect();
  for(let i=0;i<36;i++)fixtures.push(await host());
  await app.close();
  process.env.PAYOUTS_ACCOUNT_IDS=fixtures.map(x=>x.id).join(',');
  process.env.WALLET_PAID_ACCOUNTS=fixtures.map(x=>x.id).join(',');
  app=await createApp(false);db=app.get(Database);redis=app.get(ValkeyClient);fake=app.get(OtpProvider);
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
      if (createdAdminRole) await admin.query(`DROP ROLE "${adminRole}"`);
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

async function proof(a:Account,purpose:'WITHDRAWAL'|'PAYOUT_METHOD_CHANGE',intent:string){
 // OTP budgets have their own twelve race/security tests. Advance only this fixture's resend clock.
 const {phone_hash}=(await owner.query('SELECT phone_hash FROM users WHERE id=$1',[a.id])).rows[0];
 await redis.redis.del(namespace+'otp:cooldown:'+phone_hash);
 const sent=await send('POST','/auth/step-up/send',a,{purpose,intent_id:intent});assert.equal(sent.statusCode,200,sent.body);
 const code=fake.outbox.at(-1)!.code;
 const verified=await send('POST','/auth/step-up/verify',a,{purpose,intent_id:intent,challenge_id:sent.json().challenge.challenge_id,code});assert.equal(verified.statusCode,200,verified.body);
 return verified.json().step_up_token as string;
}
async function beneficiary(a:Account){
 const request_key=randomUUID();
 const intent=await send('POST','/host/payout-method/intents',a,{type:'BANK',holder_name:'Synthetic Test Host',pan:'ABCDE1234F',account_number:'123456789012',ifsc:'HDFC0000001',expected_version:0,request_key});assert.equal(intent.statusCode,200,intent.body);
 const token=await proof(a,'PAYOUT_METHOD_CHANGE',intent.json().intent_id);
 const saved=await send('POST','/host/payout-method',a,{intent_id:intent.json().intent_id},{'idempotency-key':request_key,'x-step-up-token':token});assert.equal(saved.statusCode,200,saved.body);
 await app.get(FinancialKycService).provision();
 return (await get('/host/payout-method',a)).json().method;
}
async function ready(a:Account,amount=100000){
 const m=await beneficiary(a);
 await owner.query("UPDATE host_financial_kyc SET status='VERIFIED',reviewed_at=clock_timestamp() WHERE account_id=$1",[a.id]);
 await owner.query("UPDATE host_payout_methods SET verification='MANUAL_TEST' WHERE account_id=$1",[a.id]);
 const c=await owner.connect();try{await c.query('BEGIN');
 const x=(await c.query("INSERT INTO ledger_accounts(owner_id,realm,kind,unit,balance) VALUES($1,'TEST','EARNINGS','INR_PAISE',$2) RETURNING id",[a.id,amount])).rows[0];
 await c.query("INSERT INTO ledger_accounts(platform_key,realm,kind,unit) VALUES('fixture-income','TEST','CLEARING','INR_PAISE') ON CONFLICT DO NOTHING");
 const p=(await c.query("SELECT id FROM ledger_accounts WHERE platform_key='fixture-income'")).rows[0];
 if(amount){const j=(await c.query("INSERT INTO ledger_journals(operation_key,realm,unit,source,source_id) VALUES($1,'TEST','INR_PAISE','TEST_EARNING',$2) RETURNING id",[randomUUID(),a.id])).rows[0];
 await c.query('INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES($1,$2,$3),($1,$4,$5)',[j.id,x.id,amount,p.id,-amount]);}await c.query('COMMIT');}catch(e){await c.query('ROLLBACK');throw e;}finally{c.release();}
 return m;
}
async function prepared(a:Account,m:any,amount=10000){
 const q=await send('POST','/host/withdrawals/quote',a,{amount_paise:amount,currency:'INR',payout_method_id:m.id,payout_method_version:m.version});assert.equal(q.statusCode,200,q.body);
 const key=randomUUID(),quote=q.json().quote;
 const i=await send('POST','/host/withdrawals/intents',a,{quote_id:quote.id,request_key:key});assert.equal(i.statusCode,200,i.body);
 return {key,quote,intent:i.json().intent_id,token:await proof(a,'WITHDRAWAL',i.json().intent_id)};
}
async function accept(a:Account,p:Awaited<ReturnType<typeof prepared>>){return send('POST','/host/withdrawals',a,{quote_id:p.quote.id},{'idempotency-key':p.key,'x-step-up-token':p.token});}
async function money(a:Account){return (await owner.query("SELECT balance,reserved,frozen FROM ledger_accounts WHERE owner_id=$1 AND realm='TEST' AND kind='EARNINGS'",[a.id])).rows[0];}

test('financial KYC is distinct from video approval, requires proof and owned private documents',async()=>{
 const a=fixtures[0]!,other=fixtures[1]!;
 const initial=(await get('/host/kyc',a)).json();assert.equal(initial.status,'NOT_STARTED');
 const m=await beneficiary(a);assert.equal(m.state,'READY');
 const options=(await get('/host/withdrawals/options',a)).json();assert(options.blocked_reasons.includes('KYC_NOT_VERIFIED'));
 const missing=await send('POST','/host/kyc',a,{action:'SUBMIT'});assert.equal(missing.statusCode,409,missing.body);
 const bytes=await sharp({create:{width:800,height:500,channels:3,background:'white'}}).jpeg().toBuffer();
 // Use the service to exercise the local authenticated ticket path without opening a real HTTP listener.
 const {createHash}=await import('node:crypto');
 const ticket=await app.get((await import('../src/modules/uploads/application/avatar-uploads.service.js')).AvatarUploadsService).sign(a.id,a.sessionId,{deviceId:a.auth['x-device-id']!,ip:'127.0.0.1',appVersion:'1.0.0+1'} as any,{purpose:'KYC_DOCUMENT',content_type:'image/jpeg',size_bytes:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex')});
 const storage=app.get(StorageProvider);await storage.putLocal(`quarantine/${ticket.upload_id}.bin`,bytes);
 const complete=await send('POST',`/uploads/${ticket.upload_id}/complete`,a,{});assert.equal(complete.statusCode,202,complete.body);
 const job=new ProcessMediaJob(db,storage,new MediaScanner(app.get(MediaConfig)));await job.run();
 const asset=(await get(`/uploads/${ticket.upload_id}`,a)).json();assert.equal(asset.status,'APPROVED',JSON.stringify(asset));assert.equal(asset.url,null);
 const stolen=await send('POST','/host/kyc/documents',other,{upload_id:ticket.upload_id});assert.notEqual(stolen.statusCode,200);
 const attached=await send('POST','/host/kyc/documents',a,{upload_id:ticket.upload_id});assert.equal(attached.statusCode,200,attached.body);
 const submitted=await send('POST','/host/kyc',a,{action:'SUBMIT'});assert.equal(submitted.statusCode,200,submitted.body);
 assert.equal((await get('/host/kyc',a)).json().status,'IN_REVIEW');
 await assert.rejects(db.$executeRaw`UPDATE host_financial_kyc SET status='VERIFIED' WHERE account_id=${a.id}::uuid`,/PRIVILEGED_KYC_REVIEW_REQUIRED/);
 const image=await app.inject({method:'GET',url:`/v1/media/kyc/${ticket.upload_id}.webp`});assert.notEqual(image.statusCode,200);
});

test('₹100 minimum; legacy diamond and fractional contracts fail closed',async()=>{
 const a=fixtures[2]!,m=await ready(a);
 for(const body of [{amount_paise:9999,currency:'INR'},{amount_paise:10000.1,currency:'INR'},{amount_diamonds:100,currency:'INR'},{amount_paise:10000,currency:'USD'}]){
 const r=await send('POST','/host/withdrawals/quote',a,{...body,payout_method_id:m.id,payout_method_version:m.version});assert.equal(r.statusCode,422,r.body);}
 const {quote}=await prepared(a,m);
 assert.deepEqual([quote.amount_paise,quote.fee_paise,quote.withholding_paise,quote.net_paise],[10000,0,0,10000]);
 for(const field of ['fee_paise','withholding_paise']){
  await assert.rejects(owner.query(`UPDATE payout_policy_versions SET ${field}=1 WHERE id=1`),/check constraint/);
  await assert.rejects(owner.query(`UPDATE withdrawal_quotes SET ${field}=1 WHERE id=$1`,[quote.id]),/check constraint/);
 }
 assert.equal((await owner.query('SELECT count(*)::int n FROM host_withdrawals WHERE account_id=$1',[a.id])).rows[0].n,0);
});

test('acceptance reserves once, exact-key replay survives OTP consumption, and 24-hour limit serializes rivals',async()=>{
 const a=fixtures[3]!,m=await ready(a),p=await prepared(a,m),q=await prepared(a,m,15000);
 const responses=await Promise.all([accept(a,p),accept(a,q)]);assert.deepEqual(responses.map(x=>x.statusCode).sort(),[200,409]);
 const winner=responses[0]!.statusCode===200?p:q,r=responses.find(x=>x.statusCode===200)!.json().withdrawal;
 const replay=await accept(a,winner);assert.equal(replay.statusCode,200,replay.body);assert.equal(replay.json().withdrawal.id,r.id);
 const b=await money(a);assert.equal(Number(b.reserved),winner.quote.amount_paise);assert.equal(Number(b.balance),100000);
 assert.equal(new Date(r.next_withdrawal_at).getTime()-new Date(r.created_at).getTime(),86400000);
 const changed=await send('POST','/host/withdrawals',a,{quote_id:randomUUID()},{'idempotency-key':winner.key,'x-step-up-token':winner.token});assert.equal(changed.statusCode,409,changed.body);
 const other=await get(`/host/withdrawals/${r.id}`,fixtures[4]!);assert.equal(other.statusCode,404,other.body);
 await app.get(WithdrawalsService).reconcile(r.id);
 let w=(await get(`/host/withdrawals/${r.id}`,a)).json().withdrawal;assert.equal(w.status,'PROCESSING');
 const provider=(await owner.query('SELECT provider_id FROM host_withdrawals WHERE id=$1',[r.id])).rows[0].provider_id;
 await app.get(RazorpayXGateway).simulate(provider,'processed');await app.get(WithdrawalsService).reconcile(r.id);
 assert.equal(Number((await money(a)).reserved),0);assert.equal(Number((await money(a)).balance),100000-winner.quote.amount_paise);
 await app.get(WithdrawalsService).reconcile(r.id);assert.equal(Number((await money(a)).balance),100000-winner.quote.amount_paise);
 await app.get(RazorpayXGateway).simulate(provider,'reversed');await app.get(WithdrawalsService).reconcile(r.id);
 assert.equal(Number((await money(a)).balance),100000);
 w=(await get(`/host/withdrawals/${r.id}`,a)).json().withdrawal;assert.equal(w.status,'REVERSED');assert.equal(w.funds_status,'RESTORED');
 const wallet=await get('/host/wallet',a);assert.equal(wallet.statusCode,200,wallet.body);
 const totals=wallet.json();assert.equal(totals.lifetime_earned_paise,100000);
 assert((await get('/host/withdrawals/options',a)).json().blocked_reasons.includes('WITHDRAWAL_COOLDOWN'));
});

test('expired unaccepted recovery fences late submission; lost response recovers owned accepted request',async()=>{
 const a=fixtures[5]!,m=await ready(a),p=await prepared(a,m);
 assert.equal((await get(`/host/withdrawals/by-request/${p.key}`,a)).json().withdrawal,null);
 await owner.query("UPDATE payout_action_intents SET expires_at=clock_timestamp()-interval '1 second' WHERE id=$1",[p.intent]);
 const absent=await get(`/host/withdrawals/by-request/${p.key}`,a);assert.equal(absent.statusCode,409,absent.body);assert.equal(absent.json().error.details.definitive_absent,true);
 assert.notEqual((await accept(a,p)).statusCode,200);assert.equal(Number((await money(a)).reserved),0);
 const next=await prepared(a,m),accepted=await accept(a,next);assert.equal(accepted.statusCode,200,accepted.body);
 const recovered=await get(`/host/withdrawals/by-request/${next.key}`,a);assert.equal(recovered.json().withdrawal.id,accepted.json().withdrawal.id);
});

test('uncertain create keeps hold, does not auto-create again, and a signed webhook recovers it',async()=>{
 const a=fixtures[6]!,m=await ready(a),p=await prepared(a,m),r=await accept(a,p);assert.equal(r.statusCode,200,r.body);const id=r.json().withdrawal.id;
 const gateway=app.get(RazorpayXGateway),original=gateway.createPayout.bind(gateway);let calls=0,provider='';
 gateway.createPayout=async input=>{calls++;const entity=await original(input);provider=entity.id;throw new Error('Synthetic connection lost after provider accepted');};
 try{await app.get(WithdrawalsService).reconcile(id);await app.get(WithdrawalsService).reconcile(id);}finally{gateway.createPayout=original;}
 assert.equal(calls,1);assert.equal(Number((await money(a)).reserved),10000);assert.equal((await get(`/host/withdrawals/${id}`,a)).json().withdrawal.status,'REVIEW');
 await gateway.simulate(provider,'processed');
 const event={account_id:'acc_fixturemerchant',event:'payout.processed',payload:{payout:{entity:{id:provider,reference_id:id}}}},raw=JSON.stringify(event),eventId=randomUUID(),signature=createHmac('sha256','fixture-payout-webhook-secret').update(raw).digest('hex');
 const headers={'content-type':'application/json','x-razorpay-signature':signature,'x-razorpay-event-id':eventId};
 const invalid=await app.inject({method:'POST',url:'/v1/webhooks/razorpayx',headers:{...headers,'x-razorpay-signature':'0'.repeat(64)},payload:raw});assert.equal(invalid.statusCode,400,invalid.body);
 for(let i=0;i<2;i++){const hook=await app.inject({method:'POST',url:'/v1/webhooks/razorpayx',headers,payload:raw});assert.equal(hook.statusCode,200,hook.body);}
 const changed=JSON.stringify({...event,event:'payout.failed'});
 const conflict=await app.inject({method:'POST',url:'/v1/webhooks/razorpayx',headers:{...headers,'x-razorpay-signature':createHmac('sha256','fixture-payout-webhook-secret').update(changed).digest('hex')},payload:changed});
 assert.equal(conflict.statusCode,409,conflict.body);
 assert.equal((await owner.query('SELECT payload_hash FROM payout_webhook_events WHERE event_id=$1',[eventId])).rows[0].payload_hash,createHash('sha256').update(raw).digest('hex'));
 await app.get(WithdrawalsService).run();assert.equal(Number((await money(a)).reserved),0);assert.equal(Number((await money(a)).balance),90000);
 assert.equal((await get(`/host/withdrawals/${id}`,a)).json().withdrawal.status,'COMPLETED');
});

type Reviewer={id:string;token:string};
async function reviewer(capability?:'kyc_review'|'payout_review'):Promise<Reviewer>{
 const id=randomUUID(),token=randomBytes(32).toString('base64url');
 await owner.query("INSERT INTO admins(id,email,name,password_hash) VALUES($1,$2,'Payout integration reviewer','unused-fixture-password-hash')",[id,`${id}@reviewer.example.test`]);
 if(capability)await owner.query(`UPDATE admins SET ${capability}=true WHERE id=$1`,[id]);
 await owner.query("INSERT INTO admin_sessions(id,admin_id,auth_version,token_hash,expires_at) VALUES($1,$2,1,$3,clock_timestamp()+interval '1 hour')",[randomUUID(),id,createHash('sha256').update(token).digest('hex')]);
 return{id,token};
}
function review(method:Method,path:string,r:Reviewer,payload?:object){return app.inject({method,url:'/admin/v1/payouts'+path,headers:{authorization:'Bearer '+r.token},...(payload===undefined?{}:{payload})});}
async function submittedKyc(a:Account){
 const method=await beneficiary(a),bytes=await sharp({create:{width:800,height:500,channels:3,background:'#d8e6f0'}}).jpeg().toBuffer();
 const {AvatarUploadsService}=await import('../src/modules/uploads/application/avatar-uploads.service.js');
 const ticket=await app.get(AvatarUploadsService).sign(a.id,a.sessionId,{deviceId:a.auth['x-device-id']!,ip:'127.0.0.1',appVersion:'1.0.0+1'} as any,{purpose:'KYC_DOCUMENT',content_type:'image/jpeg',size_bytes:bytes.length,sha256:createHash('sha256').update(bytes).digest('hex')});
 await app.get(StorageProvider).putLocal(`quarantine/${ticket.upload_id}.bin`,bytes);
 const complete=await send('POST',`/uploads/${ticket.upload_id}/complete`,a,{});assert.equal(complete.statusCode,202,complete.body);
 await new ProcessMediaJob(db,app.get(StorageProvider),new MediaScanner(app.get(MediaConfig))).run();
 const attach=await send('POST','/host/kyc/documents',a,{upload_id:ticket.upload_id});assert.equal(attach.statusCode,200,attach.body);
 const submit=await send('POST','/host/kyc',a,{action:'SUBMIT'});assert.equal(submit.statusCode,200,submit.body);
 const document=(await owner.query('SELECT id,upload_id FROM host_kyc_documents WHERE account_id=$1',[a.id])).rows[0];
 return{method,document,next:submit.json().next,bytes:await app.get(StorageProvider).read(`kyc/${ticket.upload_id}.webp`,false,5_000_000)};
}
async function withdrawal(a:Account,id:string){return(await owner.query('SELECT * FROM host_withdrawals WHERE id=$1 AND account_id=$2',[id,a.id])).rows[0];}
async function accepted(a:Account){const method=await ready(a),p=await prepared(a,method),r=await accept(a,p);assert.equal(r.statusCode,200,r.body);return r.json().withdrawal.id as string;}
async function finalize(a:Account){
 await owner.query("UPDATE users SET status='DELETING' WHERE id=$1",[a.id]);
 await owner.query("INSERT INTO account_deletion_requests(user_id,requested_at,delete_at) VALUES($1,clock_timestamp()-interval '15 days',clock_timestamp()-interval '1 day')",[a.id]);
 await owner.query("UPDATE media_assets SET upload_expires_at=clock_timestamp()-interval '1 day',lease_until=NULL WHERE user_id=$1",[a.id]);
 const result=await db.$queryRaw<{done:boolean}[]>`SELECT finalize_account_deletion(${a.id}::uuid) done`;
 assert.equal(result[0]!.done,true);
}

test('restricted reviewers default to no capabilities; private KYC reads and matching decisions are audited atomically',async()=>{
 const a=fixtures[7]!,{method,document,bytes}=await submittedKyc(a),none=await reviewer(),kyc=await reviewer('kyc_review'),payout=await reviewer('payout_review');
 const role=(await app.get(AdminDatabase).pool.query('SELECT current_user name')).rows[0];assert.equal(role.name,adminRole);
 const defaults=(await owner.query('SELECT kyc_review,payout_review FROM admins WHERE id=$1',[none.id])).rows[0];assert.deepEqual(defaults,{kyc_review:false,payout_review:false});
 for(const r of[none,payout]){assert.equal((await review('GET',`/kyc/${a.id}`,r)).statusCode,403);assert.equal((await review('GET',`/kyc/${a.id}/documents/${document.id}?revision=1`,r)).statusCode,403);}
 assert.equal((await review('GET','/withdrawals',kyc)).statusCode,403);
 const view=await review('GET',`/kyc/${a.id}`,kyc);assert.equal(view.statusCode,200,view.body);assert.equal(view.json().identity.pan,'ABCDE1234F');assert.equal(view.json().review_basis,'MANUAL_TEST');
 const privateBytes=await review('GET',view.json().documents[0].read_path.replace('/admin/v1/payouts',''),kyc);assert.equal(privateBytes.statusCode,200,privateBytes.body);assert.deepEqual(privateBytes.rawPayload,bytes);assert.equal(privateBytes.headers['content-type'],'image/webp');assert.equal(privateBytes.headers['cache-control'],'private, no-store');
 assert.equal((await review('GET',`/kyc/${a.id}/documents/${document.id}?revision=2`,kyc)).statusCode,409);
 assert.equal((await review('GET',`/kyc/${fixtures[0]!.id}/documents/${document.id}?revision=1`,kyc)).statusCode,404);
 const decision={revision:1,method_version:method.version,decision:'APPROVED',reason:'Synthetic document and beneficiary match'};
 for(const bad of[{...decision,revision:2},{...decision,method_version:2}])assert.equal((await review('POST',`/kyc/${a.id}/decision`,kyc,bad)).statusCode,409);
 assert.equal((await review('POST',`/kyc/${a.id}/decision`,kyc,{...decision,reason:'  '})).statusCode,422);
 const approved=await review('POST',`/kyc/${a.id}/decision`,kyc,decision);assert.equal(approved.statusCode,200,approved.body);assert.equal(approved.json().status,'VERIFIED');assert.equal(approved.json().verification,'MANUAL_TEST');
 assert.equal((await review('POST',`/kyc/${a.id}/decision`,kyc,decision)).statusCode,409);
 const audit=(await owner.query('SELECT action,reason FROM payout_audit_events WHERE account_id=$1 AND actor=$2 ORDER BY created_at',[a.id,kyc.id])).rows;
 assert.deepEqual(audit.map(x=>x.action),['KYC_REVIEW_VIEWED','KYC_DOCUMENT_VIEWED','KYC_APPROVED']);assert.match(audit[2]!.reason,/revision 1; beneficiary version 1; Synthetic/);
 assert.equal((await owner.query("SELECT count(*)::int n FROM system_notices WHERE account_id=$1 AND template='PAYOUT_KYC_REVIEWED'",[a.id])).rows[0].n,1);
 await assert.rejects(app.get(AdminDatabase).pool.query("UPDATE payout_audit_events SET reason='rewritten' WHERE account_id=$1",[a.id]),{code:'42501'});
 await assert.rejects(db.$executeRaw`UPDATE payout_audit_events SET reason='rewritten' WHERE account_id=${a.id}::uuid`);
 await assert.rejects(app.get(AdminDatabase).pool.query("UPDATE users SET status='BANNED' WHERE false"),{code:'42501'});
 await owner.query('UPDATE admins SET kyc_review=false WHERE id=$1',[kyc.id]);assert.equal((await review('GET',`/kyc/${a.id}`,kyc)).statusCode,403);
});

test('manual rejection keeps payouts unavailable and only a new revision can be submitted',async()=>{
 const a=fixtures[8]!,{method}=await submittedKyc(a),kyc=await reviewer('kyc_review');
 const rejected=await review('POST',`/kyc/${a.id}/decision`,kyc,{revision:1,method_version:method.version,decision:'REJECTED',reason:'Synthetic identity details need correction'});assert.equal(rejected.statusCode,200,rejected.body);
 const info=(await get('/host/kyc',a)).json();assert.equal(info.status,'REJECTED');assert.equal(info.reason,'MANUAL_REVIEW_REJECTED');
 const audit=(await owner.query("SELECT reason FROM payout_audit_events WHERE account_id=$1 AND action='KYC_REJECTED'",[a.id])).rows;assert.equal(audit.length,1);assert.match(audit[0]!.reason,/Synthetic identity details need correction/);
 assert((await get('/host/withdrawals/options',a)).json().blocked_reasons.includes('KYC_NOT_VERIFIED'));
 const resubmit=await send('POST','/host/kyc',a,{action:'RESUBMIT'});assert.equal(resubmit.statusCode,200,resubmit.body);assert.equal(resubmit.json().revision,2);
 const noFreshDoc=await send('POST','/host/kyc',a,{action:'SUBMIT'});assert.equal(noFreshDoc.statusCode,409,noFreshDoc.body);
});

test('a new withdrawal is blocked before the rolling deadline and allowed at the database deadline',async()=>{
 const a=fixtures[9]!,id=await accepted(a),m=(await get('/host/payout-method',a)).json().method;
 await owner.query("UPDATE host_withdrawals SET accepted_at=now()-interval '24 hours'+interval '1 minute',next_withdrawal_at=now()+interval '1 minute' WHERE id=$1",[id]);
 const before=await send('POST','/host/withdrawals/quote',a,{amount_paise:10000,currency:'INR',payout_method_id:m.id,payout_method_version:m.version});assert.equal(before.statusCode,409,before.body);
 // Use one SQL timestamp so the invariant and exact boundary are both preserved.
 await owner.query("UPDATE host_withdrawals SET accepted_at=now()-interval '24 hours',next_withdrawal_at=now() WHERE id=$1",[id]);
 const p=await prepared(a,m),result=await accept(a,p);assert.equal(result.statusCode,200,result.body);assert.equal(Number((await money(a)).reserved),20000);
});

test('beneficiary replacement invalidates old quotes and proofs and requires new KYC and cooldown',async()=>{
 const a=fixtures[10]!,m=await ready(a),old=await prepared(a,m),key=randomUUID();
 const priorContact=(await owner.query('SELECT contact_id FROM host_payout_methods WHERE id=$1',[m.id])).rows[0].contact_id;
 await owner.query("UPDATE host_payout_methods SET withdraw_after=clock_timestamp()-interval '1 second' WHERE id=$1",[m.id]);
 const draft=await send('POST','/host/payout-method/intents',a,{type:'BANK',holder_name:'Synthetic Corrected Host',pan:'ABCDE1234F',account_number:'999999999012',ifsc:'HDFC0000001',expected_version:1,request_key:key});assert.equal(draft.statusCode,200,draft.body);
 const token=await proof(a,'PAYOUT_METHOD_CHANGE',draft.json().intent_id),save=await send('POST','/host/payout-method',a,{intent_id:draft.json().intent_id},{'idempotency-key':key,'x-step-up-token':token});assert.equal(save.statusCode,200,save.body);
 await app.get(FinancialKycService).provision();
 const replacement=(await owner.query('SELECT state,contact_id,fund_account_id FROM host_payout_methods WHERE account_id=$1 AND active',[a.id])).rows[0];assert.equal(replacement.state,'READY');assert.equal(replacement.contact_id,priorContact);assert(replacement.fund_account_id);
 assert.equal((await owner.query("SELECT count(*)::int n FROM payout_simulated_objects WHERE kind='CONTACT' AND payload->>'reference'=$1",[a.id])).rows[0].n,1);
 const rejected=await accept(a,old);assert.equal(rejected.statusCode,409,rejected.body);assert.equal(Number((await money(a)).reserved),0);
 assert.equal((await owner.query('SELECT consumed_at FROM account_step_ups WHERE intent_id=$1',[old.intent])).rows[0].consumed_at,null);
 const kyc=(await get('/host/kyc',a)).json();assert.equal(kyc.revision,2);assert.equal(kyc.status,'DRAFT');
 const options=(await get('/host/withdrawals/options',a)).json();assert(options.blocked_reasons.includes('KYC_NOT_VERIFIED'));assert(options.blocked_reasons.includes('PAYOUT_EDIT_COOLDOWN'));
 await owner.query("UPDATE host_financial_kyc SET status='VERIFIED' WHERE account_id=$1",[a.id]);await owner.query("UPDATE host_payout_methods SET verification='MANUAL_TEST',withdraw_after=clock_timestamp()-interval '1 second' WHERE account_id=$1 AND active",[a.id]);
 const current=(await get('/host/payout-method',a)).json().method,newProof=await prepared(a,current);
 const crossed=await send('POST','/host/withdrawals',a,{quote_id:newProof.quote.id},{'idempotency-key':newProof.key,'x-step-up-token':old.token});assert.notEqual(crossed.statusCode,200);assert.equal(Number((await money(a)).reserved),0);
 const correct=await accept(a,newProof);assert.equal(correct.statusCode,200,correct.body);
});

test('unsupported holder names are rejected before creating an intent or sending an OTP',async()=>{
 const a=fixtures[20]!,outbox=fake.outbox.length;
 for(const holder_name of ['A','Li','A'.repeat(51),'नाम Invalid','Invalid Name!']){
 const result=await send('POST','/host/payout-method/intents',a,{type:'BANK',holder_name,pan:'ABCDE1234F',account_number:'123456789012',ifsc:'HDFC0000001',expected_version:0,request_key:randomUUID()});assert.equal(result.statusCode,422,result.body);assert.equal(result.json().error.code,'PAYOUT_NAME_INVALID');}
 assert.equal(fake.outbox.length,outbox);
 assert.equal((await owner.query('SELECT count(*)::int n FROM payout_action_intents WHERE account_id=$1',[a.id])).rows[0].n,0);
 assert.equal((await owner.query('SELECT count(*)::int n FROM account_step_ups WHERE user_id=$1',[a.id])).rows[0].n,0);
});

test('NEFT quotes preserve the selected rail and source while RTGS remains outside the test amount policy',async()=>{
 const a=fixtures[21]!,m=await ready(a),options=(await get('/host/withdrawals/options',a)).json();assert.deepEqual(options.payout_modes,['IMPS','NEFT']);
 const body={amount_paise:10000,currency:'INR',payout_method_id:m.id,payout_method_version:m.version};
 const rtgs=await send('POST','/host/withdrawals/quote',a,{...body,payout_mode:'RTGS'});assert.equal(rtgs.statusCode,409,rtgs.body);
 const quoted=await send('POST','/host/withdrawals/quote',a,{...body,payout_mode:'NEFT'});assert.equal(quoted.statusCode,200,quoted.body);assert.equal(quoted.json().quote.payout_mode,'NEFT');
 const key=randomUUID(),quote=quoted.json().quote,intent=await send('POST','/host/withdrawals/intents',a,{quote_id:quote.id,request_key:key});assert.equal(intent.statusCode,200,intent.body);
 const p={key,quote,intent:intent.json().intent_id,token:await proof(a,'WITHDRAWAL',intent.json().intent_id)},result=await accept(a,p);assert.equal(result.statusCode,200,result.body);
 const row=await withdrawal(a,result.json().withdrawal.id);assert.equal(row.provider_request.mode,'NEFT');assert.equal(row.provider_request.sourceAccount,'SIMULATION');
 await app.get(WithdrawalsService).reconcile(row.id);assert.equal((await withdrawal(a,row.id)).status,'PROCESSING');
});

test('a warning after the durable claim stops dispatch and acknowledgement retries the same reserved request',async()=>{
 const a=fixtures[22]!,peer=fixtures[23]!,id=await accepted(a),call=randomUUID();
 await owner.query("INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,idempotency_key,state,room_name,ring_expires_at,ended_at,end_reason) VALUES($1,$2,$3,$4,$5,$6,$7,$8,'ENDED',$9,clock_timestamp(),clock_timestamp(),'HANGUP')",[call,peer.id,a.id,peer.sessionId,a.sessionId,peer.auth['x-device-id'],a.auth['x-device-id'],randomUUID(),'payout-warning-'+call]);
 const originalTransaction=db.$transaction.bind(db),gateway=app.get(RazorpayXGateway),originalCreate=gateway.createPayout.bind(gateway);
 let warning:WarningRecord|undefined,creates=0;
 gateway.createPayout=async input=>{creates++;return originalCreate(input);};
 // Inject the operator action only after a real transaction commits its durable dispatch claim.
 // The database, account locks, warning writer and provider simulation remain real.
 (db as any).$transaction=async(...args:any[])=>{
   const result=await(originalTransaction as any)(...args);
   if(!warning&&(await withdrawal(a,id)).status==='SUBMITTING')warning=await issueWarning(owner,{accountId:a.id,callId:call,violation:'FRAUD',expiresAt:new Date(Date.now()+3600000),actor:'integration-reviewer',operationId:randomUUID(),reason:'Synthetic warning immediately before dispatch'});
   return result;
 };
 try{await app.get(WithdrawalsService).reconcile(id);}finally{(db as any).$transaction=originalTransaction;gateway.createPayout=originalCreate;}
 assert(warning);assert.equal(creates,0);
 const stopped=await withdrawal(a,id);assert.equal(stopped.status,'REQUESTED');assert.equal(stopped.attempts,0);assert.equal(stopped.uncertain,false);assert.equal(stopped.failure_code,'STRIKE_ACK_REQUIRED');assert.equal(Number((await money(a)).reserved),10000);assert.equal(Number((await money(a)).balance),100000);
 const ack=await send('POST',`/strikes/${warning.id}/ack`,a,{});assert.equal(ack.statusCode,200,ack.body);
 gateway.createPayout=async input=>{creates++;return originalCreate(input);};try{await app.get(WithdrawalsService).reconcile(id);}finally{gateway.createPayout=originalCreate;}
 assert.equal(creates,1);assert.equal((await withdrawal(a,id)).status,'PROCESSING');assert.equal(Number((await money(a)).reserved),10000);
 assert.equal((await owner.query('SELECT count(*)::int n FROM host_withdrawal_holds WHERE withdrawal_id=$1',[id])).rows[0].n,1);
});

async function signedWebhook(id:string,provider:string){
 const eventId=randomUUID(),raw=JSON.stringify({account_id:'acc_fixturemerchant',event:'payout.processed',payload:{payout:{entity:{id:provider,reference_id:id}}}});
 const response=await app.inject({method:'POST',url:'/v1/webhooks/razorpayx',headers:{'content-type':'application/json','x-razorpay-event-id':eventId,'x-razorpay-signature':createHmac('sha256','fixture-payout-webhook-secret').update(raw).digest('hex')},payload:raw});assert.equal(response.statusCode,200,response.body);return eventId;
}
async function eventRow(eventId:string){return(await owner.query('SELECT state,attempts,lease_id,lease_until,next_attempt_at FROM payout_webhook_events WHERE event_id=$1',[eventId])).rows[0];}

test('transient webhook fetch failures retry after backoff and exhaustion retains the reservation for review',async()=>{
 const service=app.get(WithdrawalsService),gateway=app.get(RazorpayXGateway),originalFetch=gateway.fetchPayout.bind(gateway);
 const a=fixtures[23]!,id=await accepted(a);await service.reconcile(id);const provider=(await withdrawal(a,id)).provider_id;await gateway.simulate(provider,'processed');
 await owner.query("UPDATE host_withdrawals SET next_attempt_at=clock_timestamp()+interval '1 hour' WHERE id=$1",[id]);const event=await signedWebhook(id,provider);
 let calls=0;
 gateway.fetchPayout=async target=>{if(target===provider&&++calls===1)throw new PayoutGatewayFailure('UNCERTAIN',true);return originalFetch(target);};
 try{
 await service.run();let stored=await eventRow(event);assert.equal(stored.state,'RECEIVED');assert.equal(stored.attempts,1);assert.equal(stored.lease_id,null);assert.equal(stored.lease_until,null);assert.equal(Number((await money(a)).reserved),10000);
 await service.run();assert.equal(calls,1,'A webhook must respect its persisted retry backoff');
 await owner.query("UPDATE payout_webhook_events SET next_attempt_at=clock_timestamp()-interval '1 second' WHERE event_id=$1",[event]);await service.run();stored=await eventRow(event);assert.equal(stored.state,'DONE');assert.equal(stored.attempts,2);assert.equal(Number((await money(a)).reserved),0);assert.equal(Number((await money(a)).balance),90000);
 }finally{gateway.fetchPayout=originalFetch;}
 const b=fixtures[1]!,other=await accepted(b);await service.reconcile(other);const otherProvider=(await withdrawal(b,other)).provider_id;await owner.query("UPDATE host_withdrawals SET next_attempt_at=clock_timestamp()+interval '1 hour' WHERE id=$1",[other]);const exhausted=await signedWebhook(other,otherProvider);let failures=0;
 gateway.fetchPayout=async target=>{if(target===otherProvider){failures++;throw new PayoutGatewayFailure('UNCERTAIN',true);}return originalFetch(target);};
 try{
 for(let attempt=1;attempt<=5;attempt++){await owner.query("UPDATE payout_webhook_events SET next_attempt_at=clock_timestamp()-interval '1 second' WHERE event_id=$1",[exhausted]);await service.run();const stored=await eventRow(exhausted);assert.equal(stored.attempts,attempt);assert.equal(stored.state,attempt===5?'REVIEW':'RECEIVED');}
 await service.run();assert.equal(failures,5);assert.equal((await eventRow(exhausted)).state,'REVIEW');assert.equal(Number((await money(b)).reserved),10000);assert.equal(Number((await money(b)).balance),100000);
 }finally{gateway.fetchPayout=originalFetch;}
});

test('definite create rejection releases once, while provider failed waits for reversal without losing money',async()=>{
 const a=fixtures[11]!,id=await accepted(a),gateway=app.get(RazorpayXGateway),original=gateway.createPayout.bind(gateway);
 gateway.createPayout=async()=>{throw new PayoutGatewayFailure('REJECTED');};
 try{await app.get(WithdrawalsService).reconcile(id);}finally{gateway.createPayout=original;}
 assert.equal((await withdrawal(a,id)).status,'FAILED');assert.equal(Number((await money(a)).reserved),0);assert.equal(Number((await money(a)).balance),100000);
 await app.get(WithdrawalsService).reconcile(id);assert.equal(Number((await money(a)).reserved),0);
 const b=fixtures[12]!,second=await accepted(b);await app.get(WithdrawalsService).reconcile(second);const provider=(await withdrawal(b,second)).provider_id;
 await gateway.simulate(provider,'failed');await app.get(WithdrawalsService).reconcile(second);
 assert.equal((await withdrawal(b,second)).status,'REVIEW');assert.equal(Number((await money(b)).reserved),10000);assert.equal(Number((await money(b)).balance),100000);
 await gateway.simulate(provider,'reversed');await app.get(WithdrawalsService).reconcile(second);await app.get(WithdrawalsService).reconcile(second);
 assert.equal((await withdrawal(b,second)).funds_status,'RELEASED');assert.equal(Number((await money(b)).reserved),0);assert.equal(Number((await money(b)).balance),100000);
 const c=fixtures[13]!,third=await accepted(c);await app.get(WithdrawalsService).reconcile(third);const other=(await withdrawal(c,third)).provider_id;
 await gateway.simulate(other,'rejected');await app.get(WithdrawalsService).reconcile(third);assert.equal((await withdrawal(c,third)).status,'FAILED');assert.equal(Number((await money(c)).reserved),0);assert.equal(Number((await money(c)).balance),100000);
});

test('dispatch pause drains accepted provider payouts; erasure cancels unattempted requests and preserves late settlement',async()=>{
 const a=fixtures[14]!,id=await accepted(a),b=fixtures[15]!,unattempted=await accepted(b),service=app.get(WithdrawalsService),gateway=app.get(RazorpayXGateway);
 await service.reconcile(id);const provider=(await withdrawal(a,id)).provider_id;
 const env=app.get(Environment),previous=env.values.PAYOUTS_DISPATCH_ENABLED;env.values.PAYOUTS_DISPATCH_ENABLED='false';
 try{await service.reconcile(unattempted);assert.equal((await withdrawal(b,unattempted)).attempts,0);await gateway.simulate(provider,'processed');await service.reconcile(id);assert.equal(Number((await money(a)).balance),90000);}finally{env.values.PAYOUTS_DISPATCH_ENABLED=previous;}
 await finalize(b);assert.equal((await withdrawal(b,unattempted)).status,'CANCELLED');assert.equal(Number((await money(b)).reserved),0);assert.equal((await money(b)).frozen,true);
 const c=fixtures[16]!,late=await accepted(c);await service.reconcile(late);const lateProvider=(await withdrawal(c,late)).provider_id;
 await finalize(c);assert.equal((await money(c)).frozen,true);assert.equal(Number((await money(c)).reserved),10000);
 const erased=(await owner.query('SELECT u.status,u.phone_e164,k.identity_encrypted,m.details_encrypted FROM users u JOIN host_financial_kyc k ON k.account_id=u.id JOIN host_payout_methods m ON m.account_id=u.id WHERE u.id=$1',[c.id])).rows[0];assert.deepEqual(erased,{status:'DELETED',phone_e164:null,identity_encrypted:null,details_encrypted:null});
 await gateway.simulate(lateProvider,'processed');await service.reconcile(late);assert.equal(Number((await money(c)).reserved),0);assert.equal(Number((await money(c)).balance),90000);
 await gateway.simulate(lateProvider,'reversed');await service.reconcile(late);await service.reconcile(late);assert.equal(Number((await money(c)).balance),100000);assert.equal((await money(c)).frozen,true);
 assert.equal((await owner.query("SELECT count(*)::int n FROM ledger_journals WHERE source='WITHDRAWAL' AND source_id=$1",[late])).rows[0].n,1);
 assert.equal((await owner.query("SELECT count(*)::int n FROM ledger_journals WHERE source='WITHDRAWAL_REVERSAL' AND source_id=$1",[late])).rows[0].n,1);
});

test('payout reviewers can simulate only known TEST provider objects with an immutable reason',async()=>{
 const a=fixtures[17]!,id=await accepted(a),r=await reviewer('payout_review'),kyc=await reviewer('kyc_review');
 assert.equal((await review('POST',`/withdrawals/${id}/reconcile`,kyc,{reason:'Synthetic reconciliation'})).statusCode,403);
 const missing=await review('POST',`/withdrawals/${id}/simulate`,r,{status:'processed',reason:'Synthetic settlement'});assert.equal(missing.statusCode,409,missing.body);
 const reconciled=await review('POST',`/withdrawals/${id}/reconcile`,r,{reason:'Synthetic reconciliation'});assert.equal(reconciled.statusCode,200,reconciled.body);
 const simulated=await review('POST',`/withdrawals/${id}/simulate`,r,{status:'processed',reason:'Synthetic settlement'});assert.equal(simulated.statusCode,200,simulated.body);assert.equal((await withdrawal(a,id)).status,'COMPLETED');assert.equal(Number((await money(a)).balance),90000);
 const audit=(await owner.query('SELECT action,reason FROM payout_audit_events WHERE account_id=$1 AND actor=$2 ORDER BY created_at',[a.id,r.id])).rows;assert.equal(audit.length,3);assert(audit.some(x=>x.reason.includes('Synthetic settlement')));
});

test('unsettled call earnings are excluded from the withdrawable balance until settlement',async()=>{
 const a=fixtures[18]!,caller=fixtures[19]!,method=await ready(a,0),call=randomUUID();
 await owner.query("INSERT INTO call_sessions(id,caller_id,host_id,caller_session_id,host_session_id,caller_device_id,host_device_id,idempotency_key,state,room_name,ring_expires_at) VALUES($1,$2,$3,$4,$5,$6,$7,$8,'ACTIVE',$9,clock_timestamp()+interval '1 minute')",[call,caller.id,a.id,caller.sessionId,a.sessionId,caller.auth['x-device-id'],a.auth['x-device-id'],randomUUID(),'payout-unsettled-'+call]);
 await owner.query("INSERT INTO call_billing_states(call_id,pricing_version_id,mode,host_earned_paise) SELECT $1,id,'voice',15000 FROM wallet_pricing_versions ORDER BY created_at DESC LIMIT 1",[call]);
 const client=await owner.connect();try{await client.query('BEGIN');const earning=(await client.query("UPDATE ledger_accounts SET balance=15000 WHERE owner_id=$1 AND kind='EARNINGS' RETURNING id",[a.id])).rows[0];const clearing=(await client.query("SELECT id FROM ledger_accounts WHERE platform_key='fixture-income'")).rows[0];const journal=(await client.query("INSERT INTO ledger_journals(operation_key,realm,unit,source,source_id) VALUES($1,'TEST','INR_PAISE','CALL',$2) RETURNING id",[randomUUID(),call])).rows[0];await client.query('INSERT INTO ledger_lines(journal_id,account_id,amount) VALUES($1,$2,15000),($1,$3,-15000)',[journal.id,earning.id,clearing.id]);await client.query('COMMIT');}catch(error){await client.query('ROLLBACK');throw error;}finally{client.release();}
 let options=(await get('/host/withdrawals/options',a)).json();assert.equal(options.available_paise,0);assert.equal(options.pending_earnings_paise,15000);
 const blocked=await send('POST','/host/withdrawals/quote',a,{amount_paise:10000,currency:'INR',payout_method_id:method.id,payout_method_version:method.version});assert.equal(blocked.statusCode,409,blocked.body);
 await owner.query('UPDATE call_billing_states SET settled_at=clock_timestamp() WHERE call_id=$1',[call]);options=(await get('/host/withdrawals/options',a)).json();assert.equal(options.available_paise,15000);
 const p=await prepared(a,method);assert.equal(p.quote.amount_paise,10000);
});


test('TEST KYC retention expires abandoned and retired documents, preserves current review and retries partial erasure',async()=>{
 const draft=await host(),rejected=await host(),pending=await host(),verified=await host(),recent=await host();
 for(const [a,status,revision,age] of [[draft,'DRAFT',3,8],[rejected,'REJECTED',2,8],[pending,'IN_REVIEW',1,20],[verified,'VERIFIED',1,20],[recent,'DRAFT',2,0]] as const)
  await owner.query(`INSERT INTO host_financial_kyc(account_id,status,revision,updated_at,reviewed_at)
   VALUES($1,$2,$3,clock_timestamp()-$4*interval '1 day',clock_timestamp()-$4*interval '1 day')`,[a.id,status,revision,age]);
 const storage=app.get(StorageProvider),bytes=await sharp({create:{width:10,height:10,channels:3,background:'#d8e6f0'}}).webp().toBuffer(),hash=createHash('sha256').update(bytes).digest('hex');
 async function asset(a:Account,status='APPROVED',ageHours=240,revision:number|null=null,purpose='KYC_DOCUMENT'){
  const id=randomUUID(),raw=`quarantine/${id}.bin`,key=purpose==='AVATAR'?`avatars/${id}.webp`:`kyc/${id}.webp`;
  await storage.putLocal(raw,bytes);await storage.publish(key,bytes);
  await owner.query(`INSERT INTO media_assets(id,user_id,purpose,status,content_type,expected_bytes,source_sha256,quarantine_key,
    object_key,url,sha256,byte_size,width,height,created_at,upload_expires_at)
   VALUES($1,$2,$3,$4,'image/jpeg',$5,$6,$7,$8,$9,$6,$5,10,10,clock_timestamp()-$10*interval '1 hour',clock_timestamp()-$10*interval '1 hour'+interval '5 minutes')`,
    [id,a.id,purpose,status,bytes.length,hash,raw,key,purpose==='AVATAR'?storage.avatarUrl(id):null,ageHours]);
  if(revision!==null)await owner.query(`INSERT INTO host_kyc_documents(account_id,revision,upload_id,created_at)
    VALUES($1,$2,$3,clock_timestamp()-$4*interval '1 hour')`,[a.id,revision,id,ageHours]);
  return{id,raw,key};
 }
 const orphan=await asset(draft),reviewOrphan=await asset(draft,'NEEDS_REVIEW'),rejectedOrphan=await asset(draft,'REJECTED'),young=await asset(draft,'APPROVED',2);
 const superseded=await asset(draft,'APPROVED',240,1),abandonedDraft=await asset(draft,'APPROVED',240,3),rejectedVersion=await asset(rejected,'APPROVED',240,2);
 const inReview=await asset(pending,'APPROVED',720,1),approved=await asset(verified,'APPROVED',720,1),scheduled=await asset(recent,'APPROVED',240,1),avatar=await asset(draft,'APPROVED',240,null,'AVATAR');
 const partial=await asset(draft,'APPROVED',240,1),remove=storage.removeAccountMedia.bind(storage);
 let failedOnce=false;
 storage.removeAccountMedia=async key=>{await remove(key);if(key===partial.key&&!failedOnce){failedOnce=true;throw new Error('Synthetic lost storage acknowledgement');}};
 const job=new ProcessMediaJob(db,storage,new MediaScanner(app.get(MediaConfig)));
 try{
  for(let i=0;i<5;i++)await job.run();
  for(const item of [orphan,reviewOrphan,rejectedOrphan,superseded,abandonedDraft,rejectedVersion]){
   const row=(await owner.query('SELECT status,object_key,purged_at,raw_deleted_at,sha256,source_sha256 FROM media_assets WHERE id=$1',[item.id])).rows[0];
   assert.equal(row.status,'DELETED');assert.equal(row.object_key,null);assert(row.purged_at);assert(row.raw_deleted_at);assert.equal(row.sha256,hash);assert.equal(row.source_sha256,hash);
   await assert.rejects(storage.read(item.key));await assert.rejects(storage.read(item.raw));
  }
  for(const item of [young,inReview,approved,scheduled,avatar]){
   const row=(await owner.query('SELECT status,purged_at FROM media_assets WHERE id=$1',[item.id])).rows[0];
   assert.equal(row.status,'APPROVED');assert.equal(row.purged_at,null);assert.deepEqual(await storage.read(item.key),bytes);
  }
  const deadline=(await owner.query('SELECT reason_code,available_at FROM media_assets WHERE id=$1',[scheduled.id])).rows[0];
  assert.equal(deadline.reason_code,'KYC_TEST_RETENTION_RETIRED');assert(deadline.available_at>new Date());
  await owner.query("UPDATE host_financial_kyc SET revision=revision+1,updated_at=clock_timestamp() WHERE account_id=$1",[recent.id]);
  await job.run();assert.equal((await owner.query('SELECT available_at FROM media_assets WHERE id=$1',[scheduled.id])).rows[0].available_at.getTime(),deadline.available_at.getTime(),'Later revisions must not postpone an already pinned retention deadline');
  assert(failedOnce);const failed=(await owner.query('SELECT status,object_key,purged_at FROM media_assets WHERE id=$1',[partial.id])).rows[0];
  assert.equal(failed.status,'DELETED');assert.equal(failed.object_key,partial.key);assert.equal(failed.purged_at,null);await assert.rejects(storage.read(partial.key));
  await owner.query("UPDATE media_assets SET available_at=clock_timestamp()-interval '1 second',lease_until=NULL WHERE id=ANY($1::uuid[])",[ [partial.id,scheduled.id] ]);
  await job.run();
  for(const item of [partial,scheduled])assert((await owner.query('SELECT purged_at FROM media_assets WHERE id=$1',[item.id])).rows[0].purged_at);
  assert.equal((await owner.query('SELECT count(*)::int n FROM host_kyc_documents WHERE upload_id=ANY($1::uuid[])',[[superseded.id,abandonedDraft.id,rejectedVersion.id,partial.id,scheduled.id]])).rows[0].n,5,'Retain immutable document-link/hash evidence after private bytes are purged');
 }finally{storage.removeAccountMedia=remove;}
});

for (const [index, state] of ['PENDING', 'FAILED', 'REVIEW'].entries()) {
 test(`review regression: reject KYC with a ${state} beneficiary without allowing approval`, async () => {
  const a=fixtures[24+index]!, {method}=await submittedKyc(a), actor=await reviewer('kyc_review');
  await owner.query('UPDATE host_payout_methods SET state=$2 WHERE id=$1',[method.id,state]);
  const decision={revision:1,method_version:method.version,decision:'APPROVED',reason:'Synthetic review evidence'};
  assert.equal((await review('POST',`/kyc/${a.id}/decision`,actor,decision)).statusCode,409);
  const rejected=await review('POST',`/kyc/${a.id}/decision`,actor,{...decision,decision:'REJECTED',reason_code:'INVALID_PAN'});
  assert.equal(rejected.statusCode,200,rejected.body);
  assert.equal((await get('/host/kyc',a)).json().status,'REJECTED');
 });
}

test('review regression: a fetch failure cannot demote a completed withdrawal or change its money', async () => {
 const a=fixtures[27]!, id=await accepted(a), service=app.get(WithdrawalsService), gateway=app.get(RazorpayXGateway);
 await service.reconcile(id);
 const provider=(await withdrawal(a,id)).provider_id;
 await gateway.simulate(provider,'processed');await service.reconcile(id);
 const before=await withdrawal(a,id), funds=await money(a), fetch=gateway.fetchPayout.bind(gateway);
 gateway.fetchPayout=async()=>{throw new PayoutGatewayFailure('UNCERTAIN',true);};
 try {await service.reconcile(id);} finally {gateway.fetchPayout=fetch;}
 const after=await withdrawal(a,id);
 assert.equal(after.status,'COMPLETED');assert.equal(after.funds_status,'DEBITED');
 assert.equal(after.completed_at.getTime(),before.completed_at.getTime());
 assert.equal(after.failure_code,before.failure_code);assert.equal(after.lease_id,null);
 assert.deepEqual(await money(a),funds);
});

test('review regression: transient reads preserve processing and review rows require explicit reconciliation', async () => {
 const a=fixtures[28]!, id=await accepted(a), service=app.get(WithdrawalsService), gateway=app.get(RazorpayXGateway);
 await service.reconcile(id);const provider=(await withdrawal(a,id)).provider_id, fetch=gateway.fetchPayout.bind(gateway);
 gateway.fetchPayout=async(id)=>{if(id===provider)throw new PayoutGatewayFailure('UNCERTAIN',true);return fetch(id);};
 try {await service.reconcile(id);} finally {gateway.fetchPayout=fetch;}
 assert.equal((await withdrawal(a,id)).status,'PROCESSING');assert.equal(Number((await money(a)).reserved),10000);
 await owner.query("UPDATE host_withdrawals SET status='REVIEW',next_attempt_at=clock_timestamp()-interval '1 second' WHERE id=$1",[id]);
 const before=await withdrawal(a,id);let reads=0;
 gateway.fetchPayout=async(value)=>{if(value===provider)reads++;return fetch(value);};
 try {
  await service.run();assert.equal(reads,0);
  assert.equal((await withdrawal(a,id)).attempts,before.attempts);
  await service.reconcile(id);assert.equal(reads,1);
 } finally {gateway.fetchPayout=fetch;}
 assert.equal((await withdrawal(a,id)).status,'PROCESSING');
});

test('review regression: rejected details remain editable after resubmit and cancel during cooldown', async () => {
 const a=fixtures[30]!,{method}=await submittedKyc(a),actor=await reviewer('kyc_review');
 const rejected=await review('POST',`/kyc/${a.id}/decision`,actor,{revision:1,method_version:method.version,decision:'REJECTED',reason_code:'NAME_MISMATCH',reason:'Correct the synthetic holder name'});
 assert.equal(rejected.statusCode,200,rejected.body);
 await owner.query("UPDATE host_payout_methods SET withdraw_after=clock_timestamp()+interval '7 days' WHERE id=$1",[method.id]);
 const started=await send('POST','/host/kyc',a,{action:'RESUBMIT'});assert.equal(started.statusCode,200,started.body);
 assert.equal(started.json().next_action,'PAYOUT_METHOD');assert.equal(started.json().next,'PAYOUT_METHOD');
 const again=(await get('/host/kyc',a)).json();assert.equal(again.next_action,'PAYOUT_METHOD');
 const unchanged=await send('POST','/host/kyc',a,{action:'SUBMIT',revision:again.revision});
 assert.equal(unchanged.statusCode,409);assert.equal(unchanged.json().error.code,'KYC_DETAILS_REQUIRED');
 assert.equal((await get('/host/payout-method',a)).json().cooldown,null);
 const key=randomUUID(), intent=await send('POST','/host/payout-method/intents',a,{type:'BANK',holder_name:'Synthetic Corrected Host',pan:'ABCDE1234F',account_number:'123456789012',ifsc:'HDFC0000001',expected_version:method.version,request_key:key});
 assert.equal(intent.statusCode,200,intent.body);
 const token=await proof(a,'PAYOUT_METHOD_CHANGE',intent.json().intent_id);
 const saved=await send('POST','/host/payout-method',a,{intent_id:intent.json().intent_id},{'idempotency-key':key,'x-step-up-token':token});
 assert.equal(saved.statusCode,200,saved.body);assert.equal((await get('/host/kyc',a)).json().next_action,'DOCUMENT');
 assert((await get('/host/withdrawals/options',a)).json().blocked_reasons.includes('PAYOUT_EDIT_COOLDOWN'));
});

test('review regression: failed beneficiary replacement bypasses editing cooldown while withdrawal cooldown remains', async () => {
 const a=fixtures[31]!,method=await beneficiary(a);
 await owner.query("UPDATE host_payout_methods SET state='FAILED',withdraw_after=clock_timestamp()+interval '7 days' WHERE id=$1",[method.id]);
 assert.equal((await get('/host/payout-method',a)).json().cooldown,null);
 const key=randomUUID(),intent=await send('POST','/host/payout-method/intents',a,{type:'BANK',holder_name:'Synthetic Replacement Host',pan:'ABCDE1234F',account_number:'999999999012',ifsc:'HDFC0000001',expected_version:method.version,request_key:key});
 assert.equal(intent.statusCode,200,intent.body);
 const token=await proof(a,'PAYOUT_METHOD_CHANGE',intent.json().intent_id);
 const saved=await send('POST','/host/payout-method',a,{intent_id:intent.json().intent_id},{'idempotency-key':key,'x-step-up-token':token});assert.equal(saved.statusCode,200,saved.body);
 assert((await get('/host/withdrawals/options',a)).json().blocked_reasons.includes('PAYOUT_EDIT_COOLDOWN'));
});

test('review regression: wallet fields share one snapshot across concurrent earning changes', async () => {
 const a=fixtures[33]!;await ready(a);
 const wallet=app.get(WalletService),service=app.get(WithdrawalsService),balance=wallet.earningsBalance.bind(wallet),options=service.options.bind(service);
 let proceed!:()=>void;const firstRead=new Promise<void>(resolve=>{proceed=resolve;});
 (wallet as any).earningsBalance=async(...args:any[])=>{
  const value=await(balance as any)(...args);
  if(args[0]===a.id){await owner.query("UPDATE ledger_accounts SET balance=balance+10000 WHERE owner_id=$1 AND realm='TEST' AND kind='EARNINGS'",[a.id]);proceed();}
  return value;
 };
 service.options=async(user,tx)=>{if(user.id===a.id)await firstRead;return options(user,tx);};
 try {
  const response=await get('/host/wallet',a);assert.equal(response.statusCode,200,response.body);
  const body=response.json();assert.equal(body.available_paise+body.reserved_withdrawal_paise,body.approved_paise);
  assert.equal(body.available_paise,100000);assert.equal(Number((await money(a)).balance),110000);
 } finally {(wallet as any).earningsBalance=balance;service.options=options;}
});

test('review regression: document-only rejection keeps the document route and action result returns the current next step', async () => {
 const a=fixtures[34]!,{method,next}=await submittedKyc(a),actor=await reviewer('kyc_review');assert.equal(next,'WAIT');
 const result=await review('POST',`/kyc/${a.id}/decision`,actor,{revision:1,method_version:method.version,decision:'REJECTED',reason_code:'DOCUMENT_UNCLEAR',reason:'Synthetic image needs replacement'});assert.equal(result.statusCode,200,result.body);
 const resubmit=await send('POST','/host/kyc',a,{action:'RESUBMIT'});assert.equal(resubmit.statusCode,200,resubmit.body);
 assert.equal(resubmit.json().next_action,'DOCUMENT');assert.equal(resubmit.json().next,'DOCUMENT');
 assert.equal((await get('/host/payout-method',a)).json().method.version,method.version);
});

test('review regression: RazorpayX test mode rejects simulated beneficiaries before reservation and provisions a new contact', async () => {
 const a=fixtures[32]!,method=await ready(a),access=app.get(PayoutAccess),original=access.gateway;
 const provider=new RazorpayXGateway(new Environment({...process.env,PAYOUTS_MODE:'razorpayx_test',RAZORPAYX_KEY_ID:'rzp_test_fixture',RAZORPAYX_KEY_SECRET:'synthetic-provider-secret',RAZORPAYX_SOURCE_ACCOUNT:'1234567890123456',RAZORPAYX_MERCHANT_ID:'acc_fixture',PAYOUTS_ACCOUNT_IDS:a.id}),db);
 let contacts=0,contactUsed='';
 provider.createContact=async()=>{contacts++;return 'cont_providerfixture';};
 provider.createFundAccount=async input=>{contactUsed=input.contactId;return 'fa_providerfixture';};
 (access as any).gateway=provider;
 try {
  const options=(await get('/host/withdrawals/options',a)).json();assert(options.blocked_reasons.includes('PAYOUT_METHOD_UNVERIFIED'));
  const quote=await send('POST','/host/withdrawals/quote',a,{amount_paise:10000,currency:'INR',payout_method_id:method.id,payout_method_version:method.version});assert.equal(quote.statusCode,409,quote.body);
  assert.equal(Number((await money(a)).reserved),0);assert.equal((await owner.query('SELECT count(*)::int n FROM host_withdrawals WHERE account_id=$1',[a.id])).rows[0].n,0);
  const key=randomUUID(),intent=await send('POST','/host/payout-method/intents',a,{type:'BANK',holder_name:'Synthetic Test Host',pan:'ABCDE1234F',account_number:'123456789012',ifsc:'HDFC0000001',expected_version:method.version,request_key:key});assert.equal(intent.statusCode,200,intent.body);
  const token=await proof(a,'PAYOUT_METHOD_CHANGE',intent.json().intent_id),saved=await send('POST','/host/payout-method',a,{intent_id:intent.json().intent_id},{'idempotency-key':key,'x-step-up-token':token});assert.equal(saved.statusCode,200,saved.body);
  await app.get(FinancialKycService).provision();
  assert.equal(contacts,1);assert.equal(contactUsed,'cont_providerfixture');
  assert.equal((await get('/host/kyc',a)).json().status,'DRAFT');
 } finally {(access as any).gateway=original;}
});

test('review regression: mismatched provider evidence requires review but never demotes an already settled payout', async () => {
 const a=fixtures[35]!,id=await accepted(a),service=app.get(WithdrawalsService),gateway=app.get(RazorpayXGateway);
 await service.reconcile(id);const provider=(await withdrawal(a,id)).provider_id,fetch=gateway.fetchPayout.bind(gateway);
 const mismatch=async(value:string)=>{const entity=await fetch(value);return value===provider?{...entity,amountPaise:entity.amountPaise+1}:entity;};
 gateway.fetchPayout=mismatch;
 try {await service.reconcile(id);} finally {gateway.fetchPayout=fetch;}
 const held=await withdrawal(a,id);assert.equal(held.status,'REVIEW');assert.equal(held.failure_code,'PAYOUT_EVIDENCE_MISMATCH');
 assert.equal(held.funds_status,'RESERVED');assert.equal(Number((await money(a)).balance),100000);
 await gateway.simulate(provider,'processed');await service.reconcile(id);
 const settled=await withdrawal(a,id),funds=await money(a);gateway.fetchPayout=mismatch;
 try {await service.reconcile(id);} finally {gateway.fetchPayout=fetch;}
 const unchanged=await withdrawal(a,id);assert.equal(unchanged.status,'COMPLETED');assert.equal(unchanged.funds_status,'DEBITED');
 assert.equal(unchanged.completed_at.getTime(),settled.completed_at.getTime());assert.equal(unchanged.failure_code,'PAYOUT_EVIDENCE_MISMATCH');assert.deepEqual(await money(a),funds);
});
