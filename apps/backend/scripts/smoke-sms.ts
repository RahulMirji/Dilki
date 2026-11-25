import { createApp } from '../src/bootstrap.js';
import { Environment } from '../src/platform/config/environment.js';
import { randomUUID } from 'node:crypto';
import { createInterface } from 'node:readline/promises';

const app = await createApp(false);
try {
  const env = app.get(Environment);
  if (env.provider !== 'two_factor') throw new Error('Select two_factor for a live delivery');
  const phone = env.values.OTP_SMOKE_PHONE;
  if (!phone || !/^\+91[6-9]\d{9}$/.test(phone))
    throw new Error('Set OTP_SMOKE_PHONE to the intended Indian mobile number');
  const id = randomUUID();
  const headers = { 'x-device-id': id, 'x-app-version': '1.0.0+1' };
  const sent = await app.inject({ method: 'POST', url: '/v1/auth/otp/send', headers, payload: { phone } });
  if (sent.statusCode !== 200)
    throw new Error(`SMS send returned ${sent.statusCode} ${sent.json().error?.code}`);
  console.log('Provider accepted one SMS. Enter the received code to verify handset delivery.');
  const input = createInterface({ input: process.stdin, output: process.stdout });
  const code = (await input.question('OTP: ')).trim();
  input.close();
  const verified = await app.inject({
    method: 'POST',
    url: '/v1/auth/otp/verify',
    headers,
    payload: { phone, code, device: { id, platform: 'ANDROID', app_version: '1.0.0+1' } },
  });
  if (verified.statusCode !== 200)
    throw new Error(`Verification returned ${verified.statusCode} ${verified.json().error?.code}`);
  const auth = { ...headers, authorization: `Bearer ${verified.json().access_token}` };
  const session = await app.inject({ url: '/v1/auth/session', headers: auth });
  if (session.statusCode !== 200) throw new Error('Session read failed');
  const rotated = await app.inject({
    method: 'POST',
    url: '/v1/auth/refresh',
    headers,
    payload: { refresh_token: verified.json().refresh_token },
  });
  if (rotated.statusCode !== 200) throw new Error('Refresh failed');
  const logout = await app.inject({ method: 'POST', url: '/v1/auth/logout', headers: auth });
  if (logout.statusCode !== 204) throw new Error('Logout failed');
  console.log(
    'Handset OTP, verification, session read, refresh and logout passed. Tokens were kept private.',
  );
} catch (error) {
  console.error(error instanceof Error ? error.message : 'Live SMS check failed');
  process.exitCode = 1;
} finally {
  await app.close();
}
