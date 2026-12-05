import 'reflect-metadata';
import { ValidationPipe } from '@nestjs/common';
import { NestFactory } from '@nestjs/core';
import {
  FastifyAdapter,
  type NestFastifyApplication,
} from '@nestjs/platform-fastify';
import { randomUUID } from 'node:crypto';
import { LogController } from 'fastify';
import type { IncomingMessage } from 'node:http';
import { AppModule } from './app.module.js';
import { loadEnvironment } from './platform/config/environment.js';
import { MediaConfig } from './modules/uploads/infrastructure/media-config.js';
import {
  ApiError,
  ApiExceptionFilter,
} from './platform/http/api-exception.filter.js';

const LOCAL_UPLOAD_PUT_PATH =
  /^\/v1\/uploads\/[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\/content(?:\?.*)?$/i;

export async function createApp(
  logging = true,
): Promise<NestFastifyApplication> {
  const env = loadEnvironment();
  const localMedia = new MediaConfig(env).local;
  const adapter = new FastifyAdapter({
    bodyLimit: 100 * 1024,
    requestTimeout: 15000,
    connectionTimeout: 10000,
    trustProxy: env.trustedProxies.length ? env.trustedProxies : false,
    logger: logging ? { level: 'info' } : false,
    logController: new LogController({ disableRequestLogging: true }),
    genReqId: (request: IncomingMessage) => {
      const id = request.headers['x-request-id'];
      return typeof id === 'string' && /^[a-zA-Z0-9_-]{1,64}$/.test(id)
        ? id
        : randomUUID();
    },
  });
  adapter.getInstance().addHook('onRequest', async (request, reply) => {
    reply
      .header('X-Request-Id', request.id)
      .header('Cache-Control', 'no-store')
      .header('X-Content-Type-Options', 'nosniff');
    const rawType = request.headers['content-type'];
    const mime = (typeof rawType === 'string' ? rawType : '')
      .split(';')[0]!
      .trim()
      .toLowerCase();
    if (mime.startsWith('image/') || mime.startsWith('video/')) {
      const allowedLocalPut =
        localMedia &&
        request.method === 'PUT' &&
        (request.routeOptions?.url === '/v1/uploads/:id/content' ||
          LOCAL_UPLOAD_PUT_PATH.test(request.url));
      if (!allowedLocalPut) {
        return reply.code(415).send({
          error: {
            code: 'UNSUPPORTED_MEDIA_TYPE',
            message: 'Unsupported media type.',
          },
        });
      }
    }
  });
  adapter.getInstance().addHook('onResponse', async (request, reply) => {
    request.log.info(
      {
        request_id: request.id,
        method: request.method,
        route: request.routeOptions.url,
        status: reply.statusCode,
      },
      'Request complete',
    );
  });
  const app = await NestFactory.create<NestFastifyApplication>(
    AppModule.register(localMedia),
    adapter,
    {
      logger: logging ? ['error', 'warn', 'log'] : false,
      rawBody: true,
    },
  );
  adapter.getInstance().addContentTypeParser('application/webhook+json',{parseAs:'buffer',bodyLimit:100*1024},(_req,body,done)=>done(null,body));
  if (localMedia) {
    adapter
      .getInstance()
      .addContentTypeParser(
        ['image/jpeg', 'image/png', 'image/webp'],
        { parseAs: 'buffer', bodyLimit: 5_000_000 },
        (_request, body, done) => done(null, body),
      );
    adapter.getInstance().addContentTypeParser('video/mp4',
      {parseAs:'buffer',bodyLimit:15_000_000}, (_request,body,done) => done(null,body));
  }
  app.setGlobalPrefix('v1', { exclude: ['admin/v1/{*path}'] });
  app.useGlobalFilters(new ApiExceptionFilter());
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
      exceptionFactory: (errors) =>
        new ApiError('VALIDATION_FAILED', 422, {
          fields: errors.map((e) => ({ path: e.property, code: 'INVALID' })),
        }),
    }),
  );
  app.enableCors({
    origin: ['https://admin.dilki.in'],
    allowedHeaders: [
      'Content-Type',
      'Authorization',
      'X-Device-Id',
      'X-App-Version',
      'Accept-Language',
      'X-App-Check',
      'If-None-Match',
      'Idempotency-Key',
    ],
    exposedHeaders: ['ETag'],
  });
  app.enableShutdownHooks();
  await app.init();
  await adapter.getInstance().ready();
  return app;
}
