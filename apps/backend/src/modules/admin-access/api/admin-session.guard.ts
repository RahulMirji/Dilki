import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
  SetMetadata,
} from "@nestjs/common";
import { Reflector } from "@nestjs/core";
import type { FastifyRequest } from "fastify";
import {
  AdminAuthService,
  type AdminPrincipal,
} from "../application/admin-auth.service.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

export const AdminArea = () => SetMetadata("adminArea", true);
export const AdminPublic = () => SetMetadata("adminPublic", true);
export type AdminRequest = FastifyRequest & { admin: AdminPrincipal };

@Injectable()
export class AdminSessionGuard implements CanActivate {
  constructor(
    @Inject(Reflector) private readonly reflector: Reflector,
    @Inject(AdminAuthService) private readonly auth: AdminAuthService,
  ) {}
  async canActivate(context: ExecutionContext) {
    if (
      this.reflector.getAllAndOverride("adminPublic", [
        context.getHandler(),
        context.getClass(),
      ])
    )
      return true;
    const request = context.switchToHttp().getRequest<AdminRequest>();
    const header = request.headers.authorization;
    if (!header?.startsWith("Bearer ") || header.length > 100)
      throw new ApiError("ADMIN_UNAUTHENTICATED", 401);
    request.admin = await this.auth.authenticate(header.slice(7));
    return true;
  }
}
