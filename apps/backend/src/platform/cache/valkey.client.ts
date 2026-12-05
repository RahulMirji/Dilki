import { Inject, Injectable, OnModuleDestroy } from '@nestjs/common';
import { Redis } from 'ioredis';
import { Environment } from '../config/environment.js';

@Injectable()
export class ValkeyClient implements OnModuleDestroy {
  readonly redis: Redis;
  private connecting?: Promise<void>;
  constructor(@Inject(Environment) env: Environment) {
    this.redis = new Redis(env.redisUrl, {
      lazyConnect: true,
      maxRetriesPerRequest: 1,
      commandTimeout: 1000,
      connectTimeout: 1000,
      enableOfflineQueue: false,
    });
    this.redis.on('error', () => {});
  }
  async connect() {
    if (this.redis.status === 'wait') {
      this.connecting = this.redis.connect().finally(() => {
        this.connecting = undefined;
      });
    }
    if (this.connecting) await this.connecting;
  }
  onModuleDestroy() {
    this.redis.disconnect();
  }
}
