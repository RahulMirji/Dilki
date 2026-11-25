import { Inject, Injectable } from '@nestjs/common';
import { Database } from '../../database/prisma.service.js';
import { ValkeyClient } from '../../cache/valkey.client.js';

@Injectable()
export class GetReadinessUseCase {
  private cached?: {
    until: number;
    value: { status: string; checks: { postgres: string; valkey: string } };
  };
  private pending?: Promise<{
    status: string;
    checks: { postgres: string; valkey: string };
  }>;
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(ValkeyClient) private readonly valkey: ValkeyClient,
  ) {}
  async execute() {
    if (this.cached && this.cached.until > Date.now()) return this.cached.value;
    this.pending ??= this.probe()
      .then((value) => {
        this.cached = { until: Date.now() + 2000, value };
        return value;
      })
      .finally(() => {
        this.pending = undefined;
      });
    return this.pending;
  }
  private async probe() {
    const results = await Promise.allSettled([
      this.db.$queryRaw`SELECT 1`,
      this.valkey.connect().then(() => this.valkey.redis.ping()),
    ]);
    const checks = {
      postgres: results[0].status === 'fulfilled' ? 'ok' : 'failed',
      valkey: results[1].status === 'fulfilled' ? 'ok' : 'failed',
    };
    return {
      status: Object.values(checks).every((x) => x === 'ok') ? 'ok' : 'unavailable',
      checks,
    };
  }
}
