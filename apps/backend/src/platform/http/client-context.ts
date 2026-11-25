import type { FastifyRequest } from 'fastify';
import { isUUID } from 'class-validator';
import type { ClientContext, SessionRecord, UserRecord } from '../../modules/auth/index.js';
import { ApiError } from './api-exception.filter.js';

export type AuthenticatedRequest = FastifyRequest & {
  principal: { session: SessionRecord; user: UserRecord };
};
export function clientContext(request: FastifyRequest): ClientContext {
  const id = request.headers['x-device-id'];
  const version = request.headers['x-app-version'];
  if (
    typeof id !== 'string' ||
    !isUUID(id) ||
    typeof version !== 'string' ||
    !/^\d+\.\d+\.\d+(?:\+\d+)?$/.test(version) ||
    version.length > 40
  ) {
    throw new ApiError('VALIDATION_FAILED', 422, {
      fields: [{ path: 'headers', code: 'INVALID_DEVICE_OR_VERSION' }],
    });
  }
  return {
    deviceId: id.toLowerCase(),
    appVersion: version,
    ip: request.ip,
    locale: String(request.headers['accept-language'] ?? 'en').startsWith('hi') ? 'hi' : 'en',
  };
}
