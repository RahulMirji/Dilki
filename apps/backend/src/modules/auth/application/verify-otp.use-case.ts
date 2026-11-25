import { Inject, Injectable } from '@nestjs/common';
import { OtpPolicy } from '../domain/otp-policy.js';
import { OtpStore, type ClientContext, type DeviceInput } from './ports.js';
import { SessionRepository } from './ports.js';
import { TokenIssuer } from './ports.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { sessionView } from './get-session.use-case.js';

@Injectable()
export class VerifyOtpUseCase {
  constructor(
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
    @Inject(OtpStore) private readonly store: OtpStore,
    @Inject(SessionRepository) private readonly sessions: SessionRepository,
    @Inject(TokenIssuer) private readonly signer: TokenIssuer,
  ) {}
  async execute(value: string, code: string, device: DeviceInput, ctx: ClientContext) {
    if (device.id !== ctx.deviceId)
      throw new ApiError('VALIDATION_FAILED', 422, {
        fields: [{ path: 'device.id', code: 'DEVICE_MISMATCH' }],
      });
    const phone = this.policy.phone(value);
    await this.store.verify(
      this.policy.hashPhone(phone),
      this.policy.hmac(phone, code),
      ctx,
      this.policy.hashIp(ctx.ip),
    );
    const credentials = await this.sessions.login(phone, device, ctx);
    return {
      ...(await this.signer.pair(credentials)),
      is_new_user: credentials.isNewUser,
      session: sessionView(credentials.user),
    };
  }
}
