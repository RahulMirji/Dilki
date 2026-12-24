import { Module } from "@nestjs/common";
import { APP_GUARD } from "@nestjs/core";
import { Environment } from "../../platform/config/environment.js";
import { AppCheckGuard } from "../../platform/auth/app-check.guard.js";
import { JwtAuthGuard } from "../../platform/auth/jwt-auth.guard.js";
import { AccountStatusGuard } from "../../platform/auth/account-status.guard.js";
import {
  RateLimitGuard,
  UserRateLimitGuard,
} from "../../platform/http/rate-limit.guard.js";
import { AuthController } from "./api/auth.controller.js";
import {
  OtpProvider,
  OtpStore,
  SessionRepository,
  TokenIssuer,
} from "./application/ports.js";
import { OtpPolicy } from "./domain/otp-policy.js";
import { TwoFactorOtpProvider } from "./infrastructure/two-factor-otp.provider.js";
import { FakeOtpProvider } from "./infrastructure/fake-otp.provider.js";
import { ValkeyOtpStore } from "./infrastructure/valkey-otp.store.js";
import { PrismaSessionRepository } from "./infrastructure/prisma-session.repository.js";
import { TokenSigner } from "./infrastructure/token-signer.js";
import { SendOtpUseCase } from "./application/send-otp.use-case.js";
import { VerifyOtpUseCase } from "./application/verify-otp.use-case.js";
import { RefreshSessionUseCase } from "./application/refresh-session.use-case.js";
import { LogoutUseCase } from "./application/logout.use-case.js";
import { GetSessionUseCase } from "./application/get-session.use-case.js";

@Module({
  controllers: [AuthController],
  providers: [
    {
      provide: OtpPolicy,
      inject: [Environment],
      useFactory: (env: Environment) =>
        new OtpPolicy(
          {
            otp: env.required("OTP_HMAC_KEY"),
            phone: env.required("PHONE_HASH_KEY"),
            ip: env.required("IP_HASH_KEY"),
          },
          env.testNumbers,
          env.teamPhoneHashes,
        ),
    },
    { provide: SessionRepository, useClass: PrismaSessionRepository },
    TokenSigner,
    { provide: TokenIssuer, useExisting: TokenSigner },
    {
      provide: OtpProvider,
      inject: [Environment],
      useFactory: (env: Environment) =>
        env.provider === "fake"
          ? new FakeOtpProvider()
          : new TwoFactorOtpProvider(env),
    },
    { provide: OtpStore, useClass: ValkeyOtpStore },
    SendOtpUseCase,
    VerifyOtpUseCase,
    RefreshSessionUseCase,
    LogoutUseCase,
    GetSessionUseCase,
    { provide: APP_GUARD, useClass: RateLimitGuard },
    { provide: APP_GUARD, useClass: AppCheckGuard },
    { provide: APP_GUARD, useClass: JwtAuthGuard },
    { provide: APP_GUARD, useClass: AccountStatusGuard },
    { provide: APP_GUARD, useClass: UserRateLimitGuard },
  ],
  exports: [SessionRepository, TokenSigner, OtpPolicy, OtpProvider, OtpStore],
})
export class AuthModule {}
