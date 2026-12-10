import { Inject, Injectable } from "@nestjs/common";
import { randomBytes, randomInt, randomUUID } from "node:crypto";
import { AdminDatabase } from "../infrastructure/admin-database.js";
import {
  AdminEmail,
  AdminEmailRejected,
} from "../infrastructure/admin-email.js";
import {
  AdminOtpStore,
  type AdminChallenge,
} from "../infrastructure/admin-otp.store.js";
import {
  hashAdminPassword,
  verifyAdminPassword,
} from "../domain/admin-password.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

interface AdminRow {
  id: string;
  email: string;
  name: string;
  avatar_url: string | null;
  password_hash: string;
  active: boolean;
  auth_version: number;
}
export interface AdminPrincipal {
  users_read?: boolean;
  users_manage?: boolean;
  users_delete?: boolean;
  auth_version?: number;
  kyc_review?: boolean;
  payout_review?: boolean;
  finance_read: boolean;
  pricing_write: boolean;
  id: string;
  email: string;
  name: string;
  avatar_url: string | null;
  session_id: string;
  token_hash: string;
}

@Injectable()
export class AdminAuthService {
  private dummyHash?: Promise<string>;
  constructor(
    @Inject(AdminDatabase) private readonly db: AdminDatabase,
    @Inject(AdminOtpStore) private readonly otp: AdminOtpStore,
    @Inject(AdminEmail) private readonly email: AdminEmail,
  ) {}

  private async audit(
    type: string,
    ip: string,
    admin?: Pick<AdminRow, "id" | "email">,
    account?: string,
  ) {
    await this.db.pool.query(
      `INSERT INTO admin_auth_events(id,admin_id,email_hash,ip_hash,type)
      VALUES($1,$2,$3,$4,$5)`,
      [
        randomUUID(),
        admin?.id ?? null,
        account ?? (admin ? this.otp.hash(admin.email) : null),
        this.otp.hash(ip),
        type,
      ],
    );
  }
  async login(email: string, password: string, ip: string) {
    email = email.trim().toLowerCase();
    const account = this.otp.hash(email);
    await this.otp.limit(`login:${this.otp.hash(ip)}`, 20, 60);
    await this.otp.assertUnlocked(account);
    const {
      rows: [admin],
    } = await this.db.pool.query<AdminRow>(
      "SELECT * FROM admins WHERE email=$1",
      [email],
    );
    this.dummyHash ??= hashAdminPassword(randomBytes(32).toString("hex"));
    const valid = await verifyAdminPassword(
      admin?.password_hash ?? (await this.dummyHash),
      password,
    );
    if (!admin?.active || !valid) {
      await this.otp.passwordFailed(account);
      await this.audit("LOGIN_FAILED", ip, undefined, account);
      throw new ApiError("ADMIN_CREDENTIALS_INVALID", 401);
    }
    await this.otp.passwordSucceeded(account);
    const token = randomBytes(32).toString("hex");
    return this.send(token, admin, ip);
  }
  private async send(
    token: string,
    admin: AdminRow,
    ip: string,
    previous?: AdminChallenge,
  ) {
    let code: string;
    do {
      code = randomInt(0, 1_000_000).toString().padStart(6, "0");
    } while (previous?.code_hash === this.otp.hash(`${token}:${code}`));
    const now = Date.now();
    const challenge: AdminChallenge = {
      admin_id: admin.id,
      auth_version: admin.auth_version,
      account: this.otp.hash(admin.email),
      code_hash: this.otp.hash(`${token}:${code}`),
      resend_at: now + 60_000,
      expires_at: now + 300_000,
    };
    this.email.assertConfigured();
    await this.otp.reserve(token, challenge, ip, previous !== undefined);
    try {
      await this.email.send(admin.email, code, randomUUID());
      await this.audit("OTP_SENT", ip, admin);
    } catch (error) {
      if (error instanceof AdminEmailRejected)
        await this.otp.releaseRejectedSend(token, challenge, ip);
      else await this.otp.invalidate(token, challenge.account);
      await this.audit("OTP_SEND_FAILED", ip, admin);
      throw error;
    }
    const [local, domain] = admin.email.split("@");
    return {
      challenge_token: token,
      email_hint: `${local[0]}***@${domain}`,
      resend_at: new Date(challenge.resend_at).toISOString(),
      expires_at: new Date(challenge.expires_at).toISOString(),
      expires_in: 300,
      resend_after: 60,
    };
  }
  private async challengeAdmin(token: string) {
    const challenge = await this.otp.read(token);
    const {
      rows: [admin],
    } = await this.db.pool.query<AdminRow>(
      "SELECT * FROM admins WHERE id=$1 AND active AND auth_version=$2",
      [challenge.admin_id, challenge.auth_version],
    );
    if (!admin) {
      await this.otp.invalidate(token, challenge.account);
      throw new ApiError("ADMIN_CHALLENGE_EXPIRED", 410);
    }
    return { challenge, admin };
  }
  async resend(token: string, ip: string) {
    await this.otp.limit(`resend:${this.otp.hash(ip)}`, 20, 60);
    const { admin, challenge } = await this.challengeAdmin(token);
    return this.send(token, admin, ip, challenge);
  }
  async verify(token: string, code: string, ip: string) {
    await this.otp.limit(`verify:${this.otp.hash(ip)}`, 20, 60);
    const { challenge, admin } = await this.challengeAdmin(token);
    try {
      await this.otp.consume(token, code, challenge);
    } catch (error) {
      await this.audit("OTP_FAILED", ip, admin);
      throw error;
    }
    const sessionToken = randomBytes(32).toString("base64url");
    const expiresAt = new Date(Date.now() + 8 * 60 * 60_000);
    const client = await this.db.pool.connect();
    try {
      await client.query("BEGIN");
      const result = await client.query(
        `INSERT INTO admin_sessions(id,admin_id,auth_version,token_hash,expires_at)
        SELECT $1,id,auth_version,$2,$3 FROM admins WHERE id=$4 AND active AND auth_version=$5 RETURNING id`,
        [
          randomUUID(),
          this.otp.tokenHash(sessionToken),
          expiresAt,
          admin.id,
          challenge.auth_version,
        ],
      );
      if (!result.rowCount) throw new ApiError("ADMIN_CHALLENGE_EXPIRED", 410);
      await client.query(
        `INSERT INTO admin_auth_events(id,admin_id,email_hash,ip_hash,type)
        VALUES($1,$2,$3,$4,'LOGIN_SUCCEEDED')`,
        [randomUUID(), admin.id, challenge.account, this.otp.hash(ip)],
      );
      await client.query("COMMIT");
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
    return { session_token: sessionToken, expires_at: expiresAt.toISOString() };
  }
  async authenticate(token: string): Promise<AdminPrincipal> {
    if (!/^[A-Za-z0-9_-]{43}$/.test(token))
      throw new ApiError("ADMIN_UNAUTHENTICATED", 401);
    const tokenHash = this.otp.tokenHash(token);
    const {
      rows: [principal],
    } = await this.db.pool.query<AdminPrincipal>(
      `SELECT a.id,a.email,a.name,a.avatar_url,a.finance_read,a.pricing_write,a.kyc_review,a.payout_review,
      a.users_read,a.users_manage,a.users_delete,a.auth_version,
      s.id AS session_id,s.token_hash FROM admin_sessions s JOIN admins a ON a.id=s.admin_id
      WHERE s.token_hash=$1 AND s.revoked_at IS NULL AND s.expires_at>now()
      AND a.active AND s.auth_version=a.auth_version`,
      [tokenHash],
    );
    if (!principal) throw new ApiError("ADMIN_UNAUTHENTICATED", 401);
    return principal;
  }
  async logout(principal: AdminPrincipal, ip: string) {
    const client = await this.db.pool.connect();
    try {
      await client.query("BEGIN");
      await client.query(
        "UPDATE admin_sessions SET revoked_at=COALESCE(revoked_at,now()) WHERE id=$1",
        [principal.session_id],
      );
      await client.query(
        `INSERT INTO admin_auth_events(id,admin_id,email_hash,ip_hash,type)
        VALUES($1,$2,$3,$4,'LOGOUT')`,
        [
          randomUUID(),
          principal.id,
          this.otp.hash(principal.email),
          this.otp.hash(ip),
        ],
      );
      await client.query("COMMIT");
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
    return { ok: true };
  }
}
