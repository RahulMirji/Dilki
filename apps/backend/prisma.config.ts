import { config } from 'dotenv';
import { defineConfig } from 'prisma/config';
import { fileURLToPath } from 'node:url';

config({ path: fileURLToPath(new URL('.env', import.meta.url)), quiet: true });

if (!process.env.MIGRATE_DATABASE_URL?.trim()) throw new Error('Missing MIGRATE_DATABASE_URL');

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  datasource: { url: process.env.MIGRATE_DATABASE_URL },
});
