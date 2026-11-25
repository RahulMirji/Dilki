import { Environment } from '../../../platform/config/environment.js';
import { OtpProvider, ProviderFailure } from '../application/ports.js';

export class TwoFactorOtpProvider extends OtpProvider {
  constructor(
    private readonly env: Environment,
    private readonly transport: typeof fetch = fetch,
  ) {
    super();
  }
  async send(phone: string, code: string): Promise<string> {
    const segments = [this.env.required('TWOFACTOR_API_KEY'), 'SMS', phone, code];
    if (this.env.values.TWOFACTOR_TEMPLATE_NAME) segments.push(this.env.values.TWOFACTOR_TEMPLATE_NAME);
    const url =
      this.env.required('TWOFACTOR_BASE_URL').replace(/\/$/, '') +
      '/' +
      segments.map(encodeURIComponent).join('/');
    try {
      const response = await this.transport(url, {
        method: 'GET',
        redirect: 'error',
        cache: 'no-store',
        signal: AbortSignal.timeout(this.env.number('TWOFACTOR_TIMEOUT_MS', 3000)),
        headers: { Accept: 'application/json' },
      });
      if (response.status >= 400 && response.status < 500) throw new ProviderFailure('REJECTED');
      if (!response.ok) throw new ProviderFailure('UNKNOWN');
      const text = await response.text();
      if (text.length > 8192) throw new ProviderFailure('UNKNOWN');
      const body = JSON.parse(text) as { Status?: unknown; Details?: unknown };
      if (body.Status === 'Error') throw new ProviderFailure('REJECTED');
      if (
        body.Status !== 'Success' ||
        typeof body.Details !== 'string' ||
        !body.Details ||
        body.Details.length > 200
      ) {
        throw new ProviderFailure('UNKNOWN');
      }
      return body.Details;
    } catch (error) {
      // Never retain the native error: its message or cause can include the URL and OTP.
      throw error instanceof ProviderFailure ? error : new ProviderFailure('UNKNOWN');
    }
  }
}
