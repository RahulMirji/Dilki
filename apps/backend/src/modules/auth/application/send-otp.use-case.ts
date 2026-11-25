import { Inject, Injectable, Logger } from '@nestjs/common';
import { OtpPolicy } from '../domain/otp-policy.js';
import { OtpProvider, OtpStore, ProviderFailure, type ClientContext } from './ports.js';
import { SessionRepository } from './ports.js';
import { Environment } from '../../../platform/config/environment.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';

@Injectable()
export class SendOtpUseCase {
  private readonly logger = new Logger(SendOtpUseCase.name);
  constructor(
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
    @Inject(OtpProvider) private readonly provider: OtpProvider,
    @Inject(OtpStore) private readonly store: OtpStore,
    @Inject(SessionRepository) private readonly sessions: SessionRepository,
    @Inject(Environment) private readonly env: Environment,
  ) {}
  async execute(value: string, ctx: ClientContext) {
    const phone = this.policy.phone(value);
    const hash = this.policy.hashPhone(phone);
    const code = this.policy.code(phone);
    const hmac = this.policy.hmac(phone, code);
    let reserved;
    try {
      reserved = await this.store.reserve(
        hash,
        hmac,
        ctx,
        this.policy.hashIp(ctx.ip),
        this.policy.hashSubnet(ctx.ip),
      );
    } catch (error) {
      if (error instanceof ApiError)
        await this.sessions
          .audit('OTP_SEND_REJECTED', error.code, ctx, hash)
          .catch(() => this.logger.error('OTP_AUDIT_WRITE_FAILED'));
      throw error;
    }
    let status = 'SENT';
    let id: string | null = null;
    try {
      id = await this.provider.send(phone, code);
    } catch (error) {
      status = error instanceof ProviderFailure ? error.category : 'UNKNOWN';
      if (status === 'REJECTED') await this.store.reject(hash, reserved.challengeId, ctx);
    }
    await this.sessions.delivery(hash, ctx, this.env.provider, status, id).catch(() => {
      this.logger.error('OTP_AUDIT_WRITE_FAILED');
    });
    if (status !== 'SENT')
      throw new ApiError('AUTH_OTP_SEND_FAILED', 503, null, reserved.resendAfter);
    return {
      resend_after: reserved.resendAfter,
      expires_in: this.env.number('OTP_TTL_S', 300),
      resend_at: new Date(reserved.sentAt + reserved.resendAfter * 1000).toISOString(),
      expires_at: new Date(
        reserved.sentAt + this.env.number('OTP_TTL_S', 300) * 1000,
      ).toISOString(),
      server_time: new Date().toISOString(),
    };
  }
}
