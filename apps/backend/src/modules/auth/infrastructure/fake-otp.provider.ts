import { OtpProvider } from '../application/ports.js';

export class FakeOtpProvider extends OtpProvider {
  readonly outbox: { phone: string; code: string }[] = [];
  async send(phone: string, code: string): Promise<null> {
    this.outbox.push({ phone, code });
    if (this.outbox.length > 100) this.outbox.shift();
    return null;
  }
}
