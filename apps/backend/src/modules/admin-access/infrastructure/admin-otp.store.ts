import { Inject, Injectable } from "@nestjs/common";
import { createHash, createHmac } from "node:crypto";
import { Environment } from "../../../platform/config/environment.js";
import { ValkeyClient } from "../../../platform/cache/valkey.client.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

export interface AdminChallenge {
  admin_id: string;
  auth_version: number;
  account: string;
  code_hash: string;
  resend_at: number;
  expires_at: number;
}

@Injectable()
export class AdminOtpStore {
  constructor(
    @Inject(ValkeyClient) private readonly client: ValkeyClient,
    @Inject(Environment) private readonly env: Environment,
  ) {}
  private key(suffix: string) {
    return `${this.env.values.REDIS_KEY_PREFIX ?? "dilki:"}admin:${suffix}`;
  }
  hash(value: string) {
    return createHmac("sha256", this.env.required("OTP_HMAC_KEY"))
      .update(`admin:v1:${value}`)
      .digest("hex");
  }
  tokenHash(token: string) {
    return createHash("sha256").update(token).digest("hex");
  }
  private async eval(
    script: string,
    keys: string[],
    args: (string | number)[] = [],
  ) {
    try {
      await this.client.connect();
      return await this.client.redis.eval(
        script,
        keys.length,
        ...keys.map((k) => this.key(k)),
        ...args,
      );
    } catch (error) {
      if (error instanceof ApiError) throw error;
      throw new ApiError("SERVICE_UNAVAILABLE", 503, null, 5);
    }
  }
  async limit(identity: string, maximum: number, seconds: number) {
    const ttl = Number(
      await this.eval(
        `local n=redis.call('INCR',KEYS[1]);
      if n==1 then redis.call('EXPIRE',KEYS[1],ARGV[2]) end;
      if n>tonumber(ARGV[1]) then return redis.call('TTL',KEYS[1]) end; return 0`,
        [`limit:${identity}`],
        [maximum, seconds],
      ),
    );
    if (ttl)
      throw new ApiError("ADMIN_RATE_LIMITED", 429, null, Math.max(1, ttl));
  }
  async assertUnlocked(account: string) {
    const ttl = Number(
      await this.eval("return redis.call('TTL',KEYS[1])", [`lock:${account}`]),
    );
    if (ttl > 0) throw new ApiError("ADMIN_RATE_LIMITED", 429, null, ttl);
  }
  async passwordFailed(account: string) {
    await this.eval(
      `local n=redis.call('INCR',KEYS[1]); if n==1 then redis.call('EXPIRE',KEYS[1],900) end;
      if n>=5 then redis.call('SET',KEYS[2],'1','EX',900) end; return n`,
      [`password-fails:${account}`, `lock:${account}`],
    );
  }
  async passwordSucceeded(account: string) {
    await this.eval("return redis.call('DEL',KEYS[1])", [
      `password-fails:${account}`,
    ]);
  }
  async read(token: string): Promise<AdminChallenge> {
    if (!/^[a-f0-9]{64}$/.test(token))
      throw new ApiError("ADMIN_CHALLENGE_EXPIRED", 410);
    const raw = await this.eval("return redis.call('GET',KEYS[1])", [
      `challenge:${this.tokenHash(token)}`,
    ]);
    if (typeof raw !== "string")
      throw new ApiError("ADMIN_CHALLENGE_EXPIRED", 410);
    return JSON.parse(raw) as AdminChallenge;
  }
  async reserve(
    token: string,
    challenge: AdminChallenge,
    ip: string,
    existing = false,
  ) {
    const hash = this.tokenHash(token);
    const ttl = Number(
      await this.eval(
        `
      if ARGV[3]=='1' and redis.call('GET',KEYS[2])~=ARGV[2] then return -1 end;
      if redis.call('EXISTS',KEYS[6])==1 then return redis.call('TTL',KEYS[6]) end;
      if redis.call('EXISTS',KEYS[3])==1 then return redis.call('TTL',KEYS[3]) end;
      if tonumber(redis.call('GET',KEYS[4]) or '0')>=5 then return redis.call('TTL',KEYS[4]) end;
      if tonumber(redis.call('GET',KEYS[5]) or '0')>=20 then return redis.call('TTL',KEYS[5]) end;
      for i=4,5 do local n=redis.call('INCR',KEYS[i]); if n==1 then redis.call('EXPIRE',KEYS[i],3600) end end;
      redis.call('SET',KEYS[1],ARGV[1],'EX',300); redis.call('SET',KEYS[2],ARGV[2],'EX',300);
      redis.call('SET',KEYS[3],'1','EX',60); return 0`,
        [
          `challenge:${hash}`,
          `current:${challenge.account}`,
          `cooldown:${challenge.account}`,
          `sends:${challenge.account}`,
          `sends-ip:${this.hash(ip)}`,
          `lock:${challenge.account}`,
        ],
        [JSON.stringify(challenge), hash, existing ? "1" : "0"],
      ),
    );
    if (ttl === -1) throw new ApiError("ADMIN_CHALLENGE_EXPIRED", 410);
    if (ttl)
      throw new ApiError("ADMIN_RATE_LIMITED", 429, null, Math.max(1, ttl));
  }
  async invalidate(token: string, account: string) {
    await this.eval(
      `redis.call('DEL',KEYS[1]); if redis.call('GET',KEYS[2])==ARGV[1] then redis.call('DEL',KEYS[2]) end; return 1`,
      [`challenge:${this.tokenHash(token)}`, `current:${account}`],
      [this.tokenHash(token)],
    );
  }
  async releaseRejectedSend(
    token: string,
    challenge: AdminChallenge,
    ip: string,
  ) {
    await this.eval(
      `local raw=redis.call('GET',KEYS[1]);
      if not raw or cjson.decode(raw).code_hash~=ARGV[2] or redis.call('GET',KEYS[2])~=ARGV[1] then return 0 end;
      redis.call('DEL',KEYS[1],KEYS[2],KEYS[3]);
      for i=4,5 do local n=tonumber(redis.call('GET',KEYS[i]) or '0');
        if n==1 then redis.call('DEL',KEYS[i]) elseif n>1 then redis.call('DECR',KEYS[i]) end end;
      return 1`,
      [
        `challenge:${this.tokenHash(token)}`,
        `current:${challenge.account}`,
        `cooldown:${challenge.account}`,
        `sends:${challenge.account}`,
        `sends-ip:${this.hash(ip)}`,
      ],
      [this.tokenHash(token), challenge.code_hash],
    );
  }
  async consume(token: string, code: string, challenge: AdminChallenge) {
    const result = Number(
      await this.eval(
        `
      if redis.call('EXISTS',KEYS[3])==1 then return -2 end;
      local raw=redis.call('GET',KEYS[1]);
      if not raw or redis.call('GET',KEYS[2])~=ARGV[1] then return -1 end;
      if cjson.decode(raw).code_hash==ARGV[2] then
        redis.call('DEL',KEYS[1],KEYS[2],KEYS[4],KEYS[5]); return 1 end;
      local n=redis.call('INCR',KEYS[4]); if n==1 then redis.call('EXPIRE',KEYS[4],900) end;
      if n>=5 then redis.call('SET',KEYS[3],'1','EX',900); redis.call('DEL',KEYS[1],KEYS[2]); return -2 end;
      return 0`,
        [
          `challenge:${this.tokenHash(token)}`,
          `current:${challenge.account}`,
          `lock:${challenge.account}`,
          `otp-fails:${challenge.account}`,
          `password-fails:${challenge.account}`,
        ],
        [this.tokenHash(token), this.hash(`${token}:${code}`)],
      ),
    );
    if (result === -2) throw new ApiError("ADMIN_RATE_LIMITED", 429, null, 900);
    if (result === -1) throw new ApiError("ADMIN_CHALLENGE_EXPIRED", 410);
    if (result !== 1) throw new ApiError("ADMIN_OTP_INVALID", 401);
  }
}
