import 'reflect-metadata';
import { NestFactory } from '@nestjs/core';
import { WorkerModule } from './worker.module.js';

try {
  const worker = await NestFactory.createApplicationContext(WorkerModule);
  worker.enableShutdownHooks();
} catch {
  console.error('Worker startup failed. Check environment configuration and local services.');
  process.exitCode = 1;
}
