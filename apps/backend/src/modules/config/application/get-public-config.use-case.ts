import { Inject, Injectable } from '@nestjs/common';
import { Environment } from '../../../platform/config/environment.js';
@Injectable()
export class GetPublicConfigUseCase {
  constructor(@Inject(Environment) private readonly env: Environment) {}
  execute() {
    return {
      min_supported_version: this.env.values.MIN_SUPPORTED_VERSION ?? '1.0.0',
      maintenance: {
        active: this.env.values.MAINTENANCE_ACTIVE === 'true',
        message: null,
        eta: null,
        retry_after: 30,
      },
      features: { live_photo: false, nearby: false },
      otp: { length: 6 },
      links: {},
      server_time: new Date().toISOString(),
    };
  }
}
