import { CanActivate, ExecutionContext, Inject, Injectable } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import type { AuthenticatedRequest } from '../http/client-context.js';
import { ApiError } from '../http/api-exception.filter.js';

@Injectable()
export class AccountStatusGuard implements CanActivate {
  constructor(@Inject(Reflector) private readonly reflector: Reflector) {}
  canActivate(context: ExecutionContext) {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    if (
      !request.principal ||
      this.reflector.getAllAndOverride('restrictedAllowed', [context.getHandler(), context.getClass()])
    )
      return true;
    if (request.principal.user.status !== 'ACTIVE')
      throw new ApiError('ACCOUNT_RESTRICTED', 403, { status: request.principal.user.status });
    return true;
  }
}
