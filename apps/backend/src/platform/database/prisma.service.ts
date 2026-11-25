import { Inject, Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import { PrismaPg } from '@prisma/adapter-pg';
import { Environment } from '../config/environment.js';

@Injectable()
export class Database extends PrismaClient implements OnModuleDestroy, OnModuleInit {
  constructor(@Inject(Environment) env: Environment) {
    super({
      adapter: new PrismaPg({
        connectionString: env.databaseUrl,
        max: 10,
        connectionTimeoutMillis: 1000,
      }),
      log: [],
    });
  }
  async onModuleInit() {
    const [role] = await this.$queryRaw<{ unsafe: boolean }[]>`SELECT
      has_table_privilege(current_user,'auth_events','UPDATE') OR
      has_table_privilege(current_user,'auth_events','DELETE') OR
      has_table_privilege(current_user,'auth_events','TRUNCATE') AS unsafe`;
    if (role.unsafe) throw new Error('Runtime database role can mutate authentication history');
  }
  async onModuleDestroy() {
    await this.$disconnect();
  }
}
