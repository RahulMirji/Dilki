import { Inject, Injectable, OnModuleDestroy } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import { PrismaPg } from '@prisma/adapter-pg';
import { Environment } from '../config/environment.js';

@Injectable()
export class Database extends PrismaClient implements OnModuleDestroy {
  constructor(@Inject(Environment) env: Environment) {
    super({
      adapter: new PrismaPg({ connectionString: env.databaseUrl, max: 10, connectionTimeoutMillis: 1000 }),
      log: [],
    });
  }
  async onModuleDestroy() {
    await this.$disconnect();
  }
}
