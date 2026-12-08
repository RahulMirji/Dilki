import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
} from "@nestjs/common";
import { getApps, initializeApp } from "firebase-admin/app";
import { getAppCheck } from "firebase-admin/app-check";
import { Environment } from "../config/environment.js";
import { ApiError } from "../http/api-exception.filter.js";
import type { FastifyRequest } from "fastify";

@Injectable()
export class AppCheckGuard implements CanActivate {
  constructor(@Inject(Environment) private readonly env: Environment) {}
  async canActivate(context: ExecutionContext) {
    const request = context.switchToHttp().getRequest<FastifyRequest>();
    const sensitive = [
      "/v1/auth/otp/send",
      "/v1/auth/otp/verify",
      "/v1/auth/refresh",
      "/v1/auth/step-up/send",
      "/v1/auth/step-up/verify",
    ];
    if (
      !sensitive.includes(request.routeOptions.url ?? "") ||
      request.method !== "POST" ||
      this.env.appCheckMode === "off"
    )
      return true;
    try {
      const token = request.headers["x-app-check"];
      if (typeof token !== "string" || token.length > 8192)
        throw new Error("Missing attestation");
      const app =
        getApps().find((a) => a.name === "dilki-auth") ??
        initializeApp(
          { projectId: this.env.required("FIREBASE_PROJECT_ID") },
          "dilki-auth",
        );
      await getAppCheck(app).verifyToken(token);
    } catch {
      if (this.env.appCheckMode === "enforce")
        throw new ApiError("AUTH_APP_CHECK_FAILED", 403);
      request.log.warn({ code: "AUTH_APP_CHECK_FAILED" }, "App Check monitor");
    }
    return true;
  }
}
