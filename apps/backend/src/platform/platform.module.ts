import { Global, Module } from '@nestjs/common';
import { Environment, loadEnvironment } from './config/environment.js';
import { Database } from './database/prisma.service.js';
import { ValkeyClient } from './cache/valkey.client.js';

@Global()
@Module({
  providers: [{ provide: Environment, useFactory: loadEnvironment }, Database, ValkeyClient],
  exports: [Environment, Database, ValkeyClient],
})
export class PlatformModule {}
