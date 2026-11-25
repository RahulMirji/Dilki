import { createApp } from './bootstrap.js';
import { Environment } from './platform/config/environment.js';

try {
  const app = await createApp();
  const env = app.get(Environment);
  await app.listen(env.port, env.host);
} catch {
  console.error('Backend startup failed. Check environment configuration and local services.');
  process.exitCode = 1;
}
