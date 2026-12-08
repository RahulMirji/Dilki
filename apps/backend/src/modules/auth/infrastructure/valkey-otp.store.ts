import { Inject, Injectable, Logger } from "@nestjs/common";
import { randomUUID } from "node:crypto";
import { Environment } from "../../../platform/config/environment.js";
import { ValkeyClient } from "../../../platform/cache/valkey.client.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { OtpStore, type ClientContext } from "../application/ports.js";

const counter = `
local function count(key, seconds)
  local value = redis.call('INCR',key)
  if value == 1 then redis.call('EXPIRE',key,seconds) end
  return value
end
local function ttl(key) return math.max(1,redis.call('TTL',key)) end
`;
const reserve =
  counter +
  `
if redis.call('EXISTS',KEYS[1]) == 1 then return {'AUTH_OTP_LOCKED',ttl(KEYS[1])} end
local ip = count(KEYS[2],3600)
local device = count(KEYS[3],3600)
local subnet = count(KEYS[9],3600)
if ip > tonumber(ARGV[1]) or device > tonumber(ARGV[2]) or subnet > tonumber(ARGV[13]) then return {'AUTH_OTP_RATE_LIMITED',math.max(ttl(KEYS[2]),ttl(KEYS[3]),ttl(KEYS[9]))} end
if redis.call('EXISTS',KEYS[4]) == 1 then return {'AUTH_OTP_RATE_LIMITED',ttl(KEYS[4])} end
if tonumber(redis.call('GET',KEYS[5]) or '0') >= tonumber(ARGV[3]) then return {'AUTH_OTP_RATE_LIMITED',ttl(KEYS[5])} end
if tonumber(redis.call('GET',KEYS[6]) or '0') >= tonumber(ARGV[4]) then return {'AUTH_OTP_SEND_FAILED',ttl(KEYS[6])} end
if tonumber(redis.call('GET',KEYS[7]) or '0') >= tonumber(ARGV[5]) then return {'AUTH_OTP_SEND_FAILED',ttl(KEYS[7])} end
local n = count(KEYS[5],3600)
local hourly = count(KEYS[6],tonumber(ARGV[10]))
local daily = count(KEYS[7],tonumber(ARGV[11]))
local cooldown = math.min(tonumber(ARGV[7]),tonumber(ARGV[6])*2^(n-1))
redis.call('SET',KEYS[4],'1','EX',cooldown)
local time = redis.call('TIME')
local now = tonumber(time[1])*1000+math.floor(tonumber(time[2])/1000)
redis.call('HSET',KEYS[8],'hmac',ARGV[8],'sent_at',now,'challenge_id',ARGV[12])
redis.call('EXPIRE',KEYS[8],tonumber(ARGV[9]))
return {'OK',cooldown,now,hourly,daily}
`;
const verify =
  counter +
  `
local ip = count(KEYS[1],60)
local device = count(KEYS[2],60)
if ip > tonumber(ARGV[1]) or device > tonumber(ARGV[2]) then return {'AUTH_OTP_RATE_LIMITED',math.max(ttl(KEYS[1]),ttl(KEYS[2]))} end
if redis.call('EXISTS',KEYS[3]) == 1 then return {'AUTH_OTP_LOCKED',ttl(KEYS[3])} end
local expected = redis.call('HGET',KEYS[4],'hmac')
if not expected then return {'AUTH_OTP_EXPIRED',0} end
if ARGV[6] ~= '' and redis.call('HGET',KEYS[4],'challenge_id') ~= ARGV[6] then return {'AUTH_OTP_EXPIRED',0} end
if expected == ARGV[3] then redis.call('DEL',KEYS[4],KEYS[5]); return {'OK',0} end
local attempts = count(KEYS[5],tonumber(ARGV[5]))
if attempts >= tonumber(ARGV[4]) then
  redis.call('SET',KEYS[3],'1','EX',tonumber(ARGV[5]));redis.call('DEL',KEYS[4]);return {'AUTH_OTP_LOCKED',tonumber(ARGV[5])}
end
return {'AUTH_OTP_INVALID',tonumber(ARGV[4])-attempts}
`;

@Injectable()
export class ValkeyOtpStore extends OtpStore {
  private readonly logger = new Logger(ValkeyOtpStore.name);
  constructor(
    @Inject(Environment) private readonly env: Environment,
    @Inject(ValkeyClient) private readonly client: ValkeyClient,
  ) {
    super();
  }
  private key(suffix: string) {
    return `${this.env.values.REDIS_KEY_PREFIX ?? "dilki:"}${suffix}`;
  }
  private async script(
    script: string,
    keys: string[],
    args: (string | number)[],
  ): Promise<(string | number)[]> {
    try {
      await this.client.connect();
      return (await this.client.redis.eval(
        script,
        keys.length,
        ...keys.map((k) => this.key(k)),
        ...args,
      )) as (string | number)[];
    } catch {
      throw new ApiError("SERVICE_UNAVAILABLE", 503, null, 5);
    }
  }
  async reserve(
    phone: string,
    hmac: string,
    ctx: ClientContext,
    ip: string,
    subnet = ip,
    scope = "",
  ) {
    const challengeId = randomUUID();
    const now = Date.now();
    const hour = Math.floor(now / 3600000);
    const day = Math.floor(now / 86400000);
    const result = await this.script(
      reserve,
      [
        `otp:v2:lock:${phone}:${ctx.deviceId}`,
        `rl:send:ip:${ip}`,
        `rl:send:dev:${ctx.deviceId}`,
        `otp:cooldown:${phone}`,
        `rl:send:phone:${phone}`,
        `spend:h:${hour}`,
        `spend:d:${day}`,
        `otp:v2:${phone}:${ctx.deviceId}${scope ? ":" + scope : ""}`,
        `rl:send:subnet:${subnet}`,
      ],
      [
        this.env.number("OTP_SEND_PER_IP_PER_H", 10),
        this.env.number("OTP_SEND_PER_DEVICE_PER_H", 10),
        this.env.number("OTP_SEND_PER_PHONE_PER_H", 5),
        this.env.number("OTP_HOURLY_SEND_CAP"),
        this.env.number("OTP_DAILY_SEND_CAP"),
        Math.max(
          this.env.number("OTP_RESEND_S", 60),
          Math.ceil(this.env.number("TWOFACTOR_TIMEOUT_MS", 3000) / 1000) + 1,
        ),
        this.env.number("OTP_RESEND_MAX_S", 480),
        hmac,
        this.env.number("OTP_TTL_S", 300),
        Math.ceil(((hour + 1) * 3600000 - now) / 1000),
        Math.ceil(((day + 1) * 86400000 - now) / 1000),
        challengeId,
        this.env.number("OTP_SEND_PER_SUBNET_PER_H", 50),
      ],
    );
    this.assert(result);
    for (const [window, count, cap] of [
      ["hour", Number(result[3]), this.env.number("OTP_HOURLY_SEND_CAP")],
      ["day", Number(result[4]), this.env.number("OTP_DAILY_SEND_CAP")],
    ] as const) {
      if (count === Math.ceil(cap / 2))
        this.logger.warn({ code: "OTP_BUDGET_HALF_USED", window, count, cap });
    }
    return {
      resendAfter: Number(result[1]),
      sentAt: Number(result[2]),
      challengeId,
    };
  }
  async reject(
    phone: string,
    challengeId: string,
    ctx: ClientContext,
    scope = "",
  ) {
    await this.script(
      `if redis.call('HGET',KEYS[1],'challenge_id') == ARGV[1] then redis.call('DEL',KEYS[1]) end return {'OK'}`,
      [`otp:v2:${phone}:${ctx.deviceId}${scope ? ":" + scope : ""}`],
      [challengeId],
    );
  }
  async verify(
    phone: string,
    hmac: string,
    ctx: ClientContext,
    ip: string,
    scope = "",
    challengeId = "",
  ) {
    this.assert(
      await this.script(
        verify,
        [
          `rl:verify:ip:${ip}`,
          `rl:verify:dev:${ctx.deviceId}`,
          `otp:v2:lock:${phone}:${ctx.deviceId}`,
          `otp:v2:${phone}:${ctx.deviceId}${scope ? ":" + scope : ""}`,
          `otp:v2:fail:${phone}:${ctx.deviceId}`,
        ],
        [
          this.env.number("OTP_VERIFY_PER_IP_PER_MIN", 10),
          this.env.number("OTP_VERIFY_PER_DEVICE_PER_MIN", 10),
          hmac,
          this.env.number("OTP_MAX_ATTEMPTS", 5),
          this.env.number("OTP_LOCK_S", 900),
          challengeId,
        ],
      ),
    );
  }
  private assert(result: (string | number)[]) {
    const code = String(result[0]);
    if (code === "OK") return;
    if (code === "AUTH_OTP_INVALID")
      throw new ApiError(code, 422, { attempts_left: Number(result[1]) });
    if (code === "AUTH_OTP_EXPIRED") throw new ApiError(code, 410);
    throw new ApiError(
      code,
      code === "AUTH_OTP_SEND_FAILED" ? 503 : 429,
      null,
      Number(result[1]),
    );
  }
}
