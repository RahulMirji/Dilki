import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import type { NestFastifyApplication } from '@nestjs/platform-fastify';

export const httpMethods = ['get', 'post', 'put', 'patch', 'delete', 'head', 'options'] as const;

export function openapi(app: NestFastifyApplication) {
  const document = SwaggerModule.createDocument(
    app,
    new DocumentBuilder().setTitle('Dilki API').setVersion('1.0.0').addBearerAuth().build(),
  );
  document.components ??= {};
  document.components.schemas ??= {};
  document.components.schemas.ErrorResponse = {
    type: 'object',
    required: ['error'],
    properties: {
      error: {
        type: 'object',
        required: ['code', 'message', 'request_id', 'retry_after', 'details'],
        properties: {
          code: { type: 'string' },
          message: { type: 'string' },
          request_id: { type: 'string' },
          retry_after: { type: 'integer', nullable: true },
          details: { type: 'object', nullable: true, additionalProperties: true },
        },
      },
    },
  };
  for (const [path, item] of Object.entries(document.paths)) {
    for (const method of httpMethods) {
      const operation = item?.[method];
      if (!operation) continue;
      operation.security ??= [];
      if (!path.includes('/health/')) {
        operation.parameters = [
          ...(operation.parameters ?? []),
          ...[
            ['X-Device-Id', 'uuid'],
            ['X-App-Version', undefined],
            ['Accept-Language', undefined],
          ].filter(() => !path.startsWith('/admin/v1/') && !path.startsWith('/v1/webhooks/')).map(([name, format]) => ({
            name: name!,
            in: 'header' as const,
            required:
              name !== 'Accept-Language' && !(path.startsWith('/v1/legal/') && method === 'get'),
            schema: { type: 'string' as const, ...(format ? { format } : {}) },
          })),
        ];
        if (path.startsWith('/v1/auth/') && method === 'post' && !path.endsWith('/logout')) {
          operation.parameters.push({
            name: 'X-App-Check',
            in: 'header',
            required: true,
            schema: { type: 'string' },
            description: 'Required when App Check enforcement is enabled.',
          });
        }
        for (const status of [
          '400',
          '401',
          '403',
          '404',
          '409',
          '410',
          '413',
          '415',
          '422',
          '429',
          '500',
          '503',
        ]) {
          operation.responses[status] = {
            description: 'Error code and safe localized message',
            content: {
              'application/json': { schema: { $ref: '#/components/schemas/ErrorResponse' } },
            },
          };
        }
      }
    }
  }
  // Request DTO inheritance is represented by Swagger using allOf, so close it after evaluation.
  for (const [name, schema] of Object.entries(document.components.schemas)) {
    if (name.endsWith('Request') && !('$ref' in schema)) {
      (schema as Record<string, unknown>).unevaluatedProperties = false;
    }
  }
  document.openapi = '3.1.0';
  function nullable(value: unknown) {
    if (!value || typeof value !== 'object') return;
    const obj = value as Record<string, unknown>;
    if (obj.nullable === true && typeof obj.type === 'string') {
      obj.type = [obj.type, 'null'];
      delete obj.nullable;
    }
    for (const child of Object.values(obj)) {
      if (Array.isArray(child)) child.forEach(nullable);
      else nullable(child);
    }
  }
  nullable(document);
  return document;
}
