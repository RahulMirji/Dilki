import { Inject, Injectable } from '@nestjs/common';
import { Database } from '../../database/prisma.service.js';
import { ValkeyClient } from '../../cache/valkey.client.js';

@Injectable()
export class GetReadinessUseCase {
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(ValkeyClient) private readonly valkey: ValkeyClient,
  ) {}
  async execute() {
    const results = await Promise.allSettled([
      this.db.$queryRaw`SELECT 1`,
      this.valkey.connect().then(() => this.valkey.redis.ping()),
    ]);
    const checks = {
      postgres: results[0].status === 'fulfilled' ? 'ok' : 'failed',
      valkey: results[1].status === 'fulfilled' ? 'ok' : 'failed',
    };
    return { status: Object.values(checks).every((x) => x === 'ok') ? 'ok' : 'unavailable', checks };
  }
}
