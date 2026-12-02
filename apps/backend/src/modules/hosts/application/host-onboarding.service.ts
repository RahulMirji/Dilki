import { Inject, Injectable } from '@nestjs/common';
import { v7 as uuid } from 'uuid';
import { Prisma } from '@prisma/client';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import type { ClientContext, UserRecord } from '../../auth/application/ports.js';
import { OtpPolicy } from '../../auth/domain/otp-policy.js';
import { sessionView } from '../../auth/application/get-session.use-case.js';
import { LegalRepository } from '../../legal/application/ports.js';
import { withCurrentLegalConsent } from '../../legal/infrastructure/current-consent.js';
import { preferredLanguage } from '../../../platform/http/accept-language.js';
import { profileLanguages, profileLocales } from '../../users/domain/profile-options.catalogue.js';
import {
  assertHostApplicant,
  lockHostAccount,
} from '../../verification/application/host-account.js';
import { applicationFor } from '../../verification/application/verification.service.js';
import { CallConfig } from '../../calls/infrastructure/call-config.js';
import { HostCallHistoryService } from '../../calls/application/host-call-history.service.js';
import type { SetHostAvailabilityRequest } from '../api/dto/host-onboarding.dto.js';

@Injectable()
export class HostOnboardingService {
  async onModuleInit() {
    // A disabled sender must revoke existing background admission on restart as well.
    if (!this.calls.enabled || !this.calls.pushEnabled)
      await this.db.$executeRaw`UPDATE host_profiles SET background_until=NULL,background_unavailable_at=NULL WHERE background_until IS NOT NULL OR background_unavailable_at IS NOT NULL`;
  }
  constructor(
    @Inject(Database) private readonly db: Database,
    @Inject(CallConfig) private readonly calls: CallConfig,
    @Inject(HostCallHistoryService) private readonly history: HostCallHistoryService,
    @Inject(OtpPolicy) private readonly policy: OtpPolicy,
    @Inject(LegalRepository) private readonly legal: LegalRepository,
  ) {}

  private locale(acceptLanguage?: string) {
    return preferredLanguage(acceptLanguage, profileLocales, 'en');
  }
  async languages(user: UserRecord, acceptLanguage?: string) {
    assertHostApplicant(user);
    const [saved] = await this.db.$queryRaw<
      { languages: string[] }[]
    >`SELECT languages FROM host_profiles WHERE user_id=${user.id}::uuid`;
    const [account] = await this.db.$queryRaw<
      { languages: string[] }[]
    >`SELECT languages FROM users WHERE id=${user.id}::uuid`;
    const locale = this.locale(acceptLanguage);
    return {
      options: profileLanguages.map((l) => ({ code: l.code, name: l.names[locale] })),
      max_selected: 8,
      selected: saved?.languages.length ? saved.languages : account.languages,
    };
  }
  async saveLanguages(userId: string, sessionId: string, ctx: ClientContext, languages: string[]) {
    if (
      !languages.length ||
      languages.length > 8 ||
      new Set(languages).size !== languages.length ||
      languages.some((l) => !profileLanguages.some((known) => known.code === l))
    )
      throw new ApiError('HOST_LANGUAGES_INVALID', 422);
    return this.db.$transaction(async (tx) => {
      const user = await lockHostAccount(tx, userId, sessionId, ctx);
      if (!(await applicationFor(tx, userId)))
        throw new ApiError('USER_ONBOARDING_STATE_INVALID', 409);
      await tx.$executeRaw`INSERT INTO host_profiles(user_id,languages,languages_confirmed_at)
        VALUES(${userId}::uuid,ARRAY[${Prisma.join(languages)}]::text[],now()) ON CONFLICT(user_id)
        DO UPDATE SET languages=EXCLUDED.languages,languages_confirmed_at=COALESCE(host_profiles.languages_confirmed_at,now())`;
      return { session: sessionView(await withCurrentLegalConsent(tx, user)) };
    });
  }
  async tutorial(user: UserRecord, acceptLanguage?: string) {
    assertHostApplicant(user);
    const application = await applicationFor(this.db, user.id);
    if (application?.status !== 'APPROVED') throw new ApiError('HOST_NOT_READY', 409);
    const document = await this.legal.document('host_terms', this.locale(acceptLanguage));
    const sections: { id: string; topic: string; title: string; body: string }[] = [];
    for (const block of document.blocks) {
      if (block.type === 'heading')
        sections.push({
          id: `section-${sections.length + 1}`,
          topic: 'HOST_GUIDELINES',
          title: block.text,
          body: '',
        });
      else {
        if (!sections.length)
          sections.push({
            id: 'section-1',
            topic: 'HOST_GUIDELINES',
            title: document.title,
            body: '',
          });
        const text = block.type === 'list' ? block.items.join('\n') : block.text;
        const section = sections.at(-1)!;
        section.body += (section.body ? '\n\n' : '') + text;
      }
    }
    const [accepted] = await this.db.$queryRaw<{ any: boolean }[]>`SELECT EXISTS (
      SELECT 1 FROM legal_acceptances a JOIN legal_documents d ON d.id=a.document_id
      WHERE a.user_id=${user.id}::uuid AND d.type='host_terms') AS any`;
    return {
      sections,
      terms: {
        type: 'host_terms',
        version: document.version,
        updated: accepted.any && !user.host_onboarding?.terms_accepted,
      },
      video: null,
    };
  }
  async accept(userId: string, sessionId: string, ctx: ClientContext, version: string) {
    return this.db.$transaction(async (tx) => {
      const user = await lockHostAccount(tx, userId, sessionId, ctx);
      const application = await applicationFor(tx, userId);
      const [profile] = await tx.$queryRaw<
        { languages: string[]; languages_confirmed_at: Date | null }[]
      >`SELECT * FROM host_profiles WHERE user_id=${userId}::uuid FOR UPDATE`;
      if (
        application?.status !== 'APPROVED' ||
        !profile?.languages_confirmed_at ||
        !profile.languages.length
      )
        throw new ApiError('HOST_NOT_READY', 409);
      const [document] = await tx.$queryRaw<
        { id: string; version: string }[]
      >`SELECT id,version FROM legal_documents WHERE type='host_terms'
        AND published_at<=now() AND effective_date<=(now() AT TIME ZONE 'UTC')::date ORDER BY published_at DESC LIMIT 1`;
      if (!document) throw new ApiError('LEGAL_NOT_FOUND', 404);
      if (document.version !== version) throw new ApiError('LEGAL_VERSION_MISMATCH', 409);
      const inserted =
        await tx.$executeRaw`INSERT INTO legal_acceptances(user_id,document_id,device_id,ip_hash)
        VALUES(${userId}::uuid,${document.id}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)}) ON CONFLICT DO NOTHING`;
      const [updated] = await tx.$queryRaw<
        UserRecord[]
      >`UPDATE users SET role='HOST',onboarding_step='DONE' WHERE id=${userId}::uuid RETURNING *`;
      await tx.$executeRaw`UPDATE host_profiles SET activated_at=COALESCE(activated_at,now()),
        online_until=CASE WHEN ${inserted}>0 THEN NULL ELSE online_until END,
        background_until=CASE WHEN ${inserted}>0 THEN NULL ELSE background_until END,
        background_unavailable_at=CASE WHEN ${inserted}>0 THEN NULL ELSE background_unavailable_at END,
        availability_session_id=CASE WHEN ${inserted}>0 THEN NULL ELSE availability_session_id END,
        online_device_id=CASE WHEN ${inserted}>0 THEN NULL ELSE online_device_id END,
        presence_version=CASE WHEN ${inserted}>0 THEN gen_random_uuid() ELSE presence_version END
        WHERE user_id=${userId}::uuid`;
      if (inserted)
        await tx.$executeRaw`INSERT INTO auth_events(id,type,user_id,device_id,ip_hash,result)
        VALUES(${uuid()}::uuid,'HOST_TERMS_ACCEPTED',${userId}::uuid,${ctx.deviceId}::uuid,${this.policy.hashIp(ctx.ip)},'SUCCESS')`;
      return { session: sessionView(await withCurrentLegalConsent(tx, updated)) };
    });
  }
  private assertHost(user: UserRecord) {
    assertHostApplicant(user);
    if (
      user.role !== 'HOST' ||
      user.onboarding_step !== 'DONE' ||
      user.host_onboarding?.verification_status !== 'APPROVED'
    )
      throw new ApiError('HOST_NOT_READY', 409);
  }
  async availability(user: UserRecord, acceptLanguage?: string, deviceId?: string, tx = this.db as Prisma.TransactionClient | Database) {
    this.assertHost(user);
    const [profile] = await tx.$queryRaw<{
      languages: string[];
      languages_confirmed_at: Date | null;
      voice_enabled: boolean;
      video_enabled: boolean;
      chat_enabled: boolean;
      online_until: Date | null;
      background_until: Date | null;
      background_unavailable_at: Date | null;
      effective_until: Date | null;
      background_ready: boolean;
      online_device_id: string | null;
      presence_version: string;
      server_time: Date;
      effective_online: boolean;
      camera_granted: boolean | null;
      microphone_granted: boolean | null;
      notifications_granted: boolean | null;
      on_call: boolean;
    }[]>`SELECT p.*,clock_timestamp() AS server_time,host_availability_until(p) AS effective_until,
      EXISTS(SELECT 1 FROM devices bd JOIN sessions bs ON bs.id=p.availability_session_id
        AND bs.user_id=bd.user_id AND bs.device_id=bd.device_id
        WHERE bd.user_id=p.user_id AND bd.device_id=p.online_device_id AND bd.platform='ANDROID'
          AND bd.push_token IS NOT NULL AND bd.push_token<>'' AND bd.notifications_granted
          AND bd.microphone_granted AND bd.camera_granted
          AND bs.revoked_at IS NULL AND bs.expires_at>clock_timestamp()) AS background_ready,
      COALESCE((SELECT online FROM discovery_hosts WHERE id=p.user_id),false)
        AND COALESCE(host_availability_until(p)>clock_timestamp(),false) AS effective_online,
      d.camera_granted,d.microphone_granted,d.notifications_granted,
      EXISTS(SELECT 1 FROM call_participants c WHERE c.user_id=p.user_id) AS on_call
      FROM host_profiles p LEFT JOIN devices d ON d.user_id=p.user_id AND d.device_id=${deviceId ?? null}::uuid
      WHERE p.user_id=${user.id}::uuid`;
    if (!profile) throw new ApiError('HOST_NOT_READY', 409);
    const locale = this.locale(acceptLanguage),
      terms = user.host_onboarding?.terms_accepted ?? false,
      languages = !!profile.languages_confirmed_at && !!profile.languages.length;
    const missing: string[] = [];
    if (!terms) missing.push('TERMS');
    if (!languages) missing.push('LANGUAGES');
    if (!profile.camera_granted || !profile.microphone_granted || !profile.notifications_granted)
      missing.push('PERMISSIONS');
    if (!profile.voice_enabled && !profile.video_enabled) missing.push('CHANNELS');
    return {
      online: profile.effective_online,
      owned_by_this_device: profile.effective_online && profile.online_device_id === deviceId,
      lease_id: profile.presence_version,
      expires_at: profile.effective_online ? profile.effective_until!.toISOString() : null,
      background_expires_at: profile.effective_online && profile.background_ready && profile.background_until && profile.background_until > profile.server_time
        ? new Date(Math.min(profile.background_until.getTime(), profile.effective_until!.getTime())).toISOString() : null,
      background_reason: profile.background_unavailable_at || (profile.background_until && !profile.background_ready) ? 'PUSH_UNAVAILABLE' :
        profile.background_until && profile.background_until <= profile.server_time ? 'EXPIRED' : null,
      server_time: profile.server_time.toISOString(),
      on_call: profile.on_call,
      channels: {
        voice: profile.voice_enabled,
        video: profile.video_enabled,
        chat: profile.chat_enabled,
      },
      requirements: {
        languages: profile.languages.map(
          (code) => profileLanguages.find((l) => l.code === code)?.names[locale] ?? code,
        ),
        languages_confirmed: languages,
        terms_accepted: terms,
        missing,
      },
      auto_offline: null,
    };
  }
  async setAvailability(
    userId: string,
    sessionId: string,
    ctx: ClientContext,
    body: SetHostAvailabilityRequest,
  ) {
    if (body.background !== undefined && body.online !== true) throw new ApiError('VALIDATION_FAILED', 422);
    if (body.background && !this.calls.allows(userId)) throw new ApiError('CALL_HOST_UNAVAILABLE', 409);
    if (body.renew && (body.online !== true || !body.lease_id || body.channels))
      throw new ApiError('VALIDATION_FAILED', 422);
    return this.db.$transaction(async (tx) => {
      const current = await lockHostAccount(tx, userId, sessionId, ctx);
      this.assertHost(current);
      const [profile] = await tx.$queryRaw<{
        voice_enabled: boolean;
        video_enabled: boolean;
        online_until: Date | null;
        online_device_id: string | null;
        presence_version: string;
        lease_active: boolean;
        availability_session_id: string | null;
      }[]>`SELECT p.*,COALESCE(host_availability_until(p)>clock_timestamp() AND
          (SELECT online FROM discovery_hosts WHERE id=p.user_id),false) AS lease_active
        FROM host_profiles p WHERE p.user_id=${userId}::uuid FOR UPDATE`;
      if (!profile) throw new ApiError('HOST_NOT_READY', 409);
      if (profile.lease_active && (profile.online_device_id !== ctx.deviceId ||
        (profile.availability_session_id && profile.availability_session_id !== sessionId)))
        throw new ApiError('HOST_ONLINE_ON_ANOTHER_DEVICE', 409);
      if (body.lease_id && body.lease_id !== profile.presence_version)
        throw new ApiError('HOST_AVAILABILITY_CHANGED', 409);
      if (body.renew && !profile.lease_active)
        throw new ApiError('HOST_LEASE_EXPIRED', 409);
      const voice = body.channels?.voice ?? profile.voice_enabled,
        video = body.channels?.video ?? profile.video_enabled,
        online = body.online ?? profile.lease_active;
      if (online) {
        const [device] = await tx.$queryRaw<{
          camera_granted: boolean; microphone_granted: boolean; notifications_granted: boolean;
        }[]>`SELECT * FROM devices WHERE user_id=${userId}::uuid AND device_id=${ctx.deviceId}::uuid`;
        const missing = [];
        if (!current.host_onboarding?.terms_accepted) missing.push('TERMS');
        if (!current.host_onboarding?.languages_confirmed) missing.push('LANGUAGES');
        if (!device?.camera_granted || !device.microphone_granted || !device.notifications_granted)
          missing.push('PERMISSIONS');
        if (!voice && !video) missing.push('CHANNELS');
        if (missing.length) throw new ApiError('HOST_NOT_READY', 409, { missing });
      }
      // Channel preferences neither renew nor acquire presence. Only explicit Online or a
      // matching live renewal extends the lease; Offline invalidates every pending renewal.
      const version = body.online === false || (body.online === true && !body.renew && !profile.lease_active)
        ? uuid() : profile.presence_version;
      const background = body.background === true && this.calls.allows(userId) && this.calls.pushEnabled;
      await tx.$executeRaw`UPDATE host_profiles SET voice_enabled=${voice},video_enabled=${video},
        chat_enabled=COALESCE(${body.channels?.chat ?? null},chat_enabled),
        online_until=CASE WHEN ${body.online === false} THEN NULL
          WHEN ${body.online === true} THEN date_trunc('milliseconds',clock_timestamp())+interval '45 seconds' ELSE online_until END,
        online_device_id=CASE WHEN ${body.online === false} THEN NULL
          WHEN ${body.online === true} THEN ${ctx.deviceId}::uuid ELSE online_device_id END,
        background_until=CASE WHEN ${body.online === false} THEN NULL
          WHEN ${body.online === true} THEN CASE WHEN ${background} THEN date_trunc('milliseconds',clock_timestamp())+interval '30 minutes' ELSE NULL END ELSE background_until END,
        background_unavailable_at=CASE WHEN ${body.online === false} OR ${body.online === true} THEN NULL ELSE background_unavailable_at END,
        availability_session_id=CASE WHEN ${body.online === false} THEN NULL
          WHEN ${body.online === true} THEN ${sessionId}::uuid ELSE availability_session_id END,
        presence_version=${version}::uuid WHERE user_id=${userId}::uuid`;
      return this.availability(current, ctx.locale, ctx.deviceId, tx);
    });
  }
  stats(user: UserRecord) {
    this.assertHost(user);
    // Activity comes from terminal call records. No ledger exists, so the legacy
    // financial availability stays false and activity has its own measured flag.
    return this.history.stats(user);
  }
}
