import { createHmac, randomInt } from 'node:crypto';
import { AuthError } from './auth.errors.js';

export function underageBlockHash(phoneHash: string, phoneHashKey: string): string {
  return createHmac('sha256', Buffer.from(phoneHashKey, 'hex'))
    .update(`underage:phone:v1:${phoneHash}`)
    .digest('hex');
}

export class OtpPolicy {
  constructor(
    private readonly keys: { otp: string; phone: string; ip: string },
    private readonly testNumbers: ReadonlySet<string> = new Set(),
    private readonly allowedPhoneHashes?: ReadonlySet<string>,
  ) {}
  phone(value: string): string {
    if (!/^\+91[6-9]\d{9}$/.test(value)) throw new AuthError('AUTH_PHONE_INVALID');
    this.assertAccess(this.hashPhone(value));
    return value;
  }
  assertAccess(phoneHash: string): void {
    if (this.allowedPhoneHashes && !this.allowedPhoneHashes.has(phoneHash))
      throw new AuthError('TEAM_ACCESS_REQUIRED', 403);
  }
  code(phone: string): string {
    return this.testNumbers.has(phone)
      ? '000000'
      : randomInt(0, 1000000).toString().padStart(6, '0');
  }
  hashPhone(phone: string): string {
    return this.hash(this.keys.phone, phone);
  }
  hashUnderageBlock(phoneHash: string): string {
    return underageBlockHash(phoneHash, this.keys.phone);
  }
  hashIp(ip: string): string {
    return this.hash(this.keys.ip, this.network(ip, 64));
  }
  hashSubnet(ip: string): string {
    return this.hash(this.keys.ip, this.network(ip, 48));
  }
  private network(ip: string, prefix: 48 | 64): string {
    // Canonicalize IPv6 before aggregating by /64. IPv4-mapped addresses count as IPv4.
    if (!ip.includes(':'))
      return prefix === 64 ? ip : ip.split('.').slice(0, 3).join('.') + '.0/24';
    const canonical = new URL(`http://[${ip}]/`).hostname.slice(1, -1);
    const [left, right = ''] = canonical.split('::');
    const before = left ? left.split(':') : [];
    const after = right ? right.split(':') : [];
    const groups = [
      ...before,
      ...Array(Math.max(0, 8 - before.length - after.length)).fill('0'),
      ...after,
    ].map((x) => x.padStart(4, '0'));
    if (groups.slice(0, 5).every((x) => x === '0000') && groups[5] === 'ffff') {
      const bytes = groups
        .slice(6)
        .flatMap((x) => [parseInt(x.slice(0, 2), 16), parseInt(x.slice(2), 16)]);
      return this.network(bytes.join('.'), prefix);
    }
    return groups.slice(0, prefix === 64 ? 4 : 3).join(':') + '/' + prefix;
  }
  hmac(phone: string, code: string): string {
    return this.hash(this.keys.otp, `${phone}:${code}`);
  }
  private hash(key: string, text: string): string {
    return createHmac('sha256', Buffer.from(key, 'hex')).update(text).digest('hex');
  }
}
