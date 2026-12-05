import { CanActivate, ExecutionContext, Inject, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { isUUID } from 'class-validator';
import { TokenSigner, SessionRepository } from '../../modules/auth/index.js';
import { ApiError } from '../http/api-exception.filter.js';
import { clientContext, type AuthenticatedRequest } from '../http/client-context.js';
import { publicRoutes } from './public-routes.js';

@Injectable()
export class JwtAuthGuard implements CanActivate {
  constructor(
    @Inject(Reflector) private readonly reflector: Reflector,
    @Inject(TokenSigner) private readonly signer: TokenSigner,
    @Inject(SessionRepository) private readonly sessions: SessionRepository,
  ) {}
  async canActivate(context: ExecutionContext) {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    // Admin controllers enforce their own opaque-session guard, never mobile JWTs.
    if (this.reflector.getAllAndOverride('adminArea', [context.getHandler(), context.getClass()]))
      return true;
    const route = `${request.method} ${request.routeOptions.url}`;
    if (
      this.reflector.getAllAndOverride('public', [context.getHandler(), context.getClass()]) &&
      publicRoutes.has(route) &&
      (route !== 'POST /v1/auth/logout' ||
        (request.body as { refresh_token?: unknown } | null)?.refresh_token !== undefined)
    )
      return true;
    const ctx = clientContext(request);
    const auth = request.headers.authorization;
    if (!auth?.startsWith('Bearer ') || auth.length > 8192)
      throw new ApiError('AUTH_UNAUTHENTICATED', 401);
    const token = await this.signer.verify(auth.slice(7));
    if (
      typeof token.sid !== 'string' ||
      typeof token.sub !== 'string' ||
      !isUUID(token.sid) ||
      !isUUID(token.sub)
    )
      throw new ApiError('AUTH_UNAUTHENTICATED', 401);
    if (token.device_id !== ctx.deviceId) throw new ApiError('AUTH_DEVICE_MISMATCH', 401);
    // PostgreSQL is consulted on every authenticated request, including after a cache reset.
    request.principal = await this.sessions.active(token.sid, token.sub);
    return true;
  }
}
