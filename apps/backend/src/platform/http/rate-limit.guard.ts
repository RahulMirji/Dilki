import { CanActivate, ExecutionContext, Inject, Injectable } from '@nestjs/common';
import { Environment } from '../config/environment.js';
import { ValkeyClient } from '../cache/valkey.client.js';
import { OtpPolicy } from '../../modules/auth/index.js';
import { ApiError } from './api-exception.filter.js';
import type { AuthenticatedRequest } from './client-context.js';
import { publicRoutes } from '../auth/public-routes.js';

@Injectable()
export class RateLimitGuard implements CanActivate {
  protected readonly scope: 'ip' | 'user' = 'ip';
  constructor(
    @Inject(Environment) private readonly env: Environment,
    @Inject(ValkeyClient) private readonly client: ValkeyClient,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
  ) {}
  async canActivate(context: ExecutionContext) {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const user = request.principal?.user;
    if ((this.scope === 'user') !== Boolean(user)) return true;
    if (!user && request.routeOptions.url === '/v1/health/live') return true;
    // Before JWT validation, protected API traffic needs a coarse shared-IP budget.
    // Public/auth/admin routes retain the stricter public budget regardless of headers.
    const path = request.routeOptions.url ?? '';
    const protectedRoute = path.startsWith('/v1/') && !publicRoutes.has(`${request.method} ${path}`);
    const webhook=['/v1/webhooks/razorpay','/v1/webhooks/livekit'].includes(path);
    const identity = user ? `user:${user.id}` : `ip:${this.policy.hashIp(request.ip)}`;
    const photo = Boolean(user) && request.method === 'GET' &&
      ['/v1/hosts/:id/photo', '/v1/chats/:id/peer-photo', '/v1/calls/:id/peer-photo'].includes(path);
    const callPoll =
      request.method === 'GET' &&
      ['/v1/calls/active', '/v1/calls/:id'].includes(request.routeOptions.url ?? '');
    // Control acknowledgments must not compete with normal chat and account actions.
    const mediaState = Boolean(user) && request.method === 'POST' && path === '/v1/calls/:id/media-state';
    const chatReceipt = Boolean(user) && request.method === 'POST' &&
      ['/v1/chats/:id/read', '/v1/chats/:id/delivered'].includes(path);
    const limit = mediaState ? 90 : chatReceipt ? 180 : webhook ? 600 : callPoll
      ? user
        ? 90
        : 600
      : photo
        ? this.env.number('HOST_PHOTO_REQUESTS_PER_USER_PER_MIN', 600)
        : user
          ? this.env.number('AUTH_REQUESTS_PER_USER_PER_MIN', 120)
          : protectedRoute
            ? this.env.number('PROTECTED_REQUESTS_PER_IP_PER_MIN', 1200)
            : this.env.number('PUBLIC_REQUESTS_PER_IP_PER_MIN', 60);
    let result: number[];
    try {
      await this.client.connect();
      result = (await this.client.redis.eval(
        `local n=redis.call('INCR',KEYS[1]); if n==1 then redis.call('EXPIRE',KEYS[1],60) end; return {n,redis.call('TTL',KEYS[1])}`,
        1,
        `${this.env.values.REDIS_KEY_PREFIX ?? 'dilki:'}rl:${mediaState ? 'media-state' : chatReceipt ? 'chat-receipts' : webhook ? 'razorpay' : callPoll ? 'call-poll' : photo ? 'host-photos' : !user && protectedRoute ? 'protected' : 'requests'}:${identity}`,
      )) as number[];
    } catch {
      throw new ApiError('SERVICE_UNAVAILABLE', 503, null, 5);
    }
    if (result[0] > limit) throw new ApiError('RATE_LIMITED', 429, null, Math.max(1, result[1]));
    return true;
  }
}

@Injectable()
export class UserRateLimitGuard extends RateLimitGuard {
  protected override readonly scope = 'user' as const;
}
