export interface ClientContext {
  deviceId: string;
  ip: string;
  locale: string;
  appVersion: string;
}
export interface DeviceInput {
  id: string;
  platform: string;
  model?: string;
  os_version?: string;
  app_version: string;
}
export interface UserRecord {
  id: string;
  public_id?: string;
  phone_hash: string;
  status: string;
  role: string;
  intended_role?: string | null;
  gender?: "MALE" | "FEMALE" | null;
  onboarding_step: string;
  profile_completed_at?: Date | null;
  nickname: string | null;
  avatar_url: string | null;
  legal_acceptance_required: boolean;
  strike_pending: boolean;
  restriction: unknown;
  deletion: unknown;
  host_onboarding?: import("../../verification/application/host-onboarding-state.js").HostOnboardingState;
}
export interface SessionRecord {
  id: string;
  user_id: string;
  device_id: string;
  expires_at: Date;
  revoked_at: Date | null;
}
export interface Credentials {
  user: UserRecord;
  session: SessionRecord;
  refreshToken: string;
  isNewUser: boolean;
}
export abstract class OtpProvider {
  abstract send(phone: string, code: string): Promise<string | null>;
}
export class ProviderFailure extends Error {
  constructor(readonly category: "REJECTED" | "UNKNOWN") {
    super(category);
  }
}
export abstract class OtpStore {
  abstract reserve(
    phoneHash: string,
    hmac: string,
    ctx: ClientContext,
    ipHash: string,
    subnetHash?: string,
    scope?: string,
  ): Promise<{ resendAfter: number; sentAt: number; challengeId: string }>;
  abstract reject(
    phoneHash: string,
    challengeId: string,
    ctx: ClientContext,
    scope?: string,
  ): Promise<void>;
  abstract verify(
    phoneHash: string,
    hmac: string,
    ctx: ClientContext,
    ipHash: string,
    scope?: string,
    challengeId?: string,
  ): Promise<void>;
}

export interface DeviceRegistrationInput {
  device_id: string;
  platform: string;
  app_version: string;
  push_token?: string | null;
  voip_token?: string;
  os_version?: string;
  locale?: string;
}

export abstract class SessionRepository {
  abstract login(
    phone: string,
    device: DeviceInput,
    ctx: ClientContext,
  ): Promise<Credentials>;
  abstract refresh(raw: string, ctx: ClientContext): Promise<Credentials>;
  abstract active(
    id: string,
    userId: string,
  ): Promise<{ session: SessionRecord; user: UserRecord }>;
  abstract logoutByRefresh(raw: string, ctx: ClientContext): Promise<void>;
  abstract audit(
    type: string,
    result: string,
    ctx: ClientContext,
    phoneHash?: string,
  ): Promise<void>;
  abstract logout(
    session: SessionRecord,
    user: UserRecord,
    ctx: ClientContext,
  ): Promise<void>;
  abstract delivery(
    phoneHash: string,
    ctx: ClientContext,
    provider: string,
    status: string,
    messageId: string | null,
  ): Promise<void>;
  abstract registerDevice(
    user: UserRecord,
    ctx: ClientContext,
    data: DeviceRegistrationInput,
  ): Promise<{ id: string }>;
}

export abstract class TokenIssuer {
  abstract pair(credentials: Credentials): Promise<{
    access_token: string;
    refresh_token: string;
    token_type: string;
    expires_in: number;
  }>;
}
