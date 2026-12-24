import { config } from 'dotenv';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
import { existsSync } from 'node:fs';
import { isIP } from 'node:net';

let root = fileURLToPath(new URL('.', import.meta.url));
while (!existsSync(resolve(root, 'prisma.config.ts'))) {
  const parent = resolve(root, '..');
  if (parent === root) throw new Error('Backend root not found');
  root = parent;
}
export const backendRoot = root;

export class Environment {
  readonly appEnv: string;
  readonly host: string;
  readonly port: number;
  readonly databaseUrl: string;
  readonly redisUrl: string;
  readonly provider: 'fake' | 'two_factor';
  readonly appCheckMode: string;
  readonly testNumbers: Set<string>;
  readonly teamPhoneHashes: ReadonlySet<string> | undefined;
  readonly publicTestAccess: boolean;
  readonly trustedProxies: string[];
  constructor(readonly values: NodeJS.ProcessEnv) {
    this.appEnv = this.required('APP_ENV');
    if (!['local', 'test', 'staging', 'production'].includes(this.appEnv))
      throw new Error('Invalid APP_ENV');
    this.host = values.HOST ?? '127.0.0.1';
    this.port = this.number('PORT', 8080, 1, 65535);
    this.databaseUrl = this.required('DATABASE_URL');
    this.redisUrl = this.required('REDIS_URL');
    const provider = this.required('OTP_PROVIDER');
    if (!['fake', 'two_factor'].includes(provider)) throw new Error('Invalid OTP_PROVIDER');
    this.provider = provider as 'fake' | 'two_factor';
    this.appCheckMode = values.APP_CHECK_MODE ?? 'off';
    if (!['off', 'monitor', 'enforce'].includes(this.appCheckMode))
      throw new Error('Invalid APP_CHECK_MODE');
    this.testNumbers = new Set((values.OTP_TEST_NUMBERS ?? '').split(',').filter(Boolean));
    for (const key of ['OTP_HMAC_KEY', 'PHONE_HASH_KEY', 'IP_HASH_KEY']) {
      if (!/^[a-f0-9]{64}$/i.test(this.required(key))) throw new Error(`Invalid ${key}`);
    }
    if (
      new Set(
        ['OTP_HMAC_KEY', 'PHONE_HASH_KEY', 'IP_HASH_KEY'].map((k) => values[k]?.toLowerCase()),
      ).size !== 3
    ) {
      throw new Error('Hashing keys must be distinct');
    }
    if (this.provider === 'two_factor') {
      this.required('TWOFACTOR_API_KEY');
      const url = new URL(this.required('TWOFACTOR_BASE_URL'));
      if (url.protocol !== 'https:' || url.username || url.password || url.search || url.hash) {
        throw new Error('Invalid TWOFACTOR_BASE_URL');
      }
      if (this.testNumbers.size) throw new Error('Test numbers require fake provider');
    }
    const teamAccess = values.TEST_TEAM_ACCESS_ENABLED ?? 'false';
    if (!['true', 'false'].includes(teamAccess)) throw new Error('Invalid TEST_TEAM_ACCESS_ENABLED');
    const teamHashes = (values.TEST_TEAM_PHONE_HASHES ?? '').split(',').map((value) => value.trim()).filter(Boolean);
    if (teamAccess === 'true') {
      if (this.appEnv !== 'test' || this.provider !== 'two_factor')
        throw new Error('Team admission requires APP_ENV test and real SMS');
      if (!teamHashes.length || teamHashes.some((hash) => !/^[a-f0-9]{64}$/.test(hash)))
        throw new Error('Team admission requires valid TEST_TEAM_PHONE_HASHES');
      this.teamPhoneHashes = new Set(teamHashes);
    } else if (teamHashes.length) {
      throw new Error('TEST_TEAM_PHONE_HASHES requires TEST_TEAM_ACCESS_ENABLED');
    }
    const publicTestAccess = values.TEST_PUBLIC_ACCESS_ENABLED ?? 'false';
    if (!['true', 'false'].includes(publicTestAccess))
      throw new Error('Invalid TEST_PUBLIC_ACCESS_ENABLED');
    this.publicTestAccess = publicTestAccess === 'true';
    if (this.publicTestAccess) {
      if (this.appEnv !== 'test' || this.provider !== 'two_factor' || this.teamPhoneHashes)
        throw new Error('Public TEST access requires APP_ENV test, real SMS and unrestricted phone signup');
      if (!/^rzp_test_[A-Za-z0-9]+$/.test(values.RAZORPAY_KEY_ID ?? '') || !values.RAZORPAY_KEY_SECRET?.trim())
        throw new Error('Public TEST access requires Razorpay test collection credentials');
      if (values.PAYOUTS_MODE && !['disabled', 'razorpayx_test'].includes(values.PAYOUTS_MODE))
        throw new Error('Public TEST access allows only disabled or RazorpayX TEST payouts');
    }
    const development = ['local', 'test'].includes(this.appEnv);
    if (
      !development &&
      (this.provider === 'fake' || this.testNumbers.size || this.appCheckMode === 'off')
    ) {
      throw new Error('Development authentication settings require APP_ENV local or test');
    }
    this.trustedProxies = (values.TRUSTED_PROXY_CIDRS ?? '')
      .split(',')
      .map((value) => value.trim())
      .filter(Boolean);
    for (const cidr of this.trustedProxies) {
      const [address, prefix, extra] = cidr.split('/');
      const family = isIP(address);
      if (
        !family ||
        prefix === undefined ||
        extra !== undefined ||
        !/^\d+$/.test(prefix) ||
        Number(prefix) < 1 ||
        Number(prefix) > (family === 4 ? 32 : 128)
      ) {
        throw new Error('Invalid TRUSTED_PROXY_CIDRS: use explicit non-zero CIDRs');
      }
    }
    if (!development && !this.trustedProxies.length)
      throw new Error('TRUSTED_PROXY_CIDRS is required outside development');
    if (this.appCheckMode !== 'off') this.required('FIREBASE_PROJECT_ID');
    if (
      this.appEnv === 'production' &&
      (this.provider !== 'two_factor' || this.testNumbers.size || this.appCheckMode !== 'enforce')
    ) {
      throw new Error('Production requires live SMS and enforced App Check');
    }
    if (this.appCheckMode === 'off' && !['127.0.0.1', '::1', 'localhost'].includes(this.host)) {
      throw new Error('App Check off requires a loopback bind');
    }
    for (const [key, fallback] of Object.entries({
      OTP_TTL_S: 300,
      OTP_RESEND_S: 60,
      OTP_RESEND_MAX_S: 480,
      OTP_MAX_ATTEMPTS: 5,
      OTP_LOCK_S: 900,
      OTP_SEND_PER_PHONE_PER_H: 5,
      OTP_SEND_PER_IP_PER_H: 10,
      OTP_SEND_PER_SUBNET_PER_H: 50,
      OTP_SEND_PER_DEVICE_PER_H: 10,
      OTP_VERIFY_PER_IP_PER_MIN: 10,
      OTP_VERIFY_PER_DEVICE_PER_MIN: 10,
      ACCESS_TOKEN_TTL_S: 900,
      REFRESH_TOKEN_TTL_S: 2592000,
      SESSION_MAX_AGE_S: 15552000,
      REFRESH_GRACE_S: 30,
      TWOFACTOR_TIMEOUT_MS: 3000,
      REFRESH_PER_SESSION_PER_MIN: 6,
      AUTH_AUDIT_RETENTION_DAYS: 180,
      SMS_RETENTION_DAYS: 30,
    }))
      this.number(key, fallback);
    this.number('OTP_HOURLY_SEND_CAP');
    this.number('OTP_DAILY_SEND_CAP');
    if (
      this.number('OTP_RESEND_MAX_S', 480) <
      Math.max(
        this.number('OTP_RESEND_S', 60),
        Math.ceil(this.number('TWOFACTOR_TIMEOUT_MS', 3000) / 1000) + 1,
      )
    ) {
      throw new Error('OTP resend maximum must cover the provider timeout');
    }
  }
  required(key: string): string {
    const value = this.values[key];
    if (!value?.trim()) throw new Error(`Missing ${key}`);
    return value;
  }
  number(key: string, fallback?: number, min = 1, max = 2147483647): number {
    const raw = this.values[key] ?? fallback;
    const number = Number(raw);
    if (raw === undefined || !Number.isInteger(number) || number < min || number > max)
      throw new Error(`Invalid ${key}`);
    return number;
  }
  path(key: string): string {
    return resolve(backendRoot, this.required(key));
  }
}

export function loadEnvironment(): Environment {
  // Resolve the same backend root from source and compiled layouts.
  config({ path: resolve(backendRoot, '.env'), quiet: true });
  return new Environment(process.env);
}
