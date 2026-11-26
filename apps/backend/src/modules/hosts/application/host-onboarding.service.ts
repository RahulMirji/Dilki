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
import type { SetHostAvailabilityRequest } from '../api/dto/host-onboarding.dto.js';

@Injectable()
export class HostOnboardingService {
  constructor(
    @Inject(Database) private readonly db: Database,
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
        online_until=CASE WHEN ${inserted}>0 THEN NULL ELSE online_until END WHERE user_id=${userId}::uuid`;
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
  async availability(user: UserRecord, acceptLanguage?: string) {
    this.assertHost(user);
    const [profile] = await this.db.$queryRaw<
      {
        languages: string[];
        voice_enabled: boolean;
        video_enabled: boolean;
        chat_enabled: boolean;
        online_until: Date | null;
      }[]
    >`SELECT * FROM host_profiles WHERE user_id=${user.id}::uuid`;
    if (!profile) throw new ApiError('HOST_NOT_READY', 409);
    const locale = this.locale(acceptLanguage),
      terms = user.host_onboarding?.terms_accepted ?? false;
    return {
      online:
        terms &&
        !!profile.languages.length &&
        !!profile.online_until &&
        profile.online_until.getTime() > Date.now(),
      on_call: false,
      channels: {
        voice: profile.voice_enabled,
        video: profile.video_enabled,
        chat: profile.chat_enabled,
      },
      requirements: {
        languages: profile.languages.map(
          (code) => profileLanguages.find((l) => l.code === code)?.names[locale] ?? code,
        ),
        terms_accepted: terms,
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
    const user = await this.db.$transaction(async (tx) => {
      const current = await lockHostAccount(tx, userId, sessionId, ctx);
      this.assertHost(current);
      const [profile] = await tx.$queryRaw<
        {
          voice_enabled: boolean;
          video_enabled: boolean;
          online_until: Date | null;
          online_device_id: string | null;
        }[]
      >`SELECT * FROM host_profiles WHERE user_id=${userId}::uuid FOR UPDATE`;
      if (!profile) throw new ApiError('HOST_NOT_READY', 409);
      const voice = body.channels?.voice ?? profile.voice_enabled,
        video = body.channels?.video ?? profile.video_enabled;
      const [device] = await tx.$queryRaw<
        { camera_granted: boolean; microphone_granted: boolean; notifications_granted: boolean }[]
      >`SELECT * FROM devices
        WHERE user_id=${userId}::uuid AND device_id=${ctx.deviceId}::uuid`;
      const online =
        body.online ?? (!!profile.online_until && profile.online_until.getTime() > Date.now());
      if (online) {
        const missing = [];
        if (!current.host_onboarding?.terms_accepted) missing.push('TERMS');
        if (!current.host_onboarding?.languages_confirmed) missing.push('LANGUAGES');
        if (!device?.camera_granted || !device.microphone_granted || !device.notifications_granted)
          missing.push('PERMISSIONS');
        if (!voice && !video) missing.push('CHANNELS');
        if (missing.length) throw new ApiError('HOST_NOT_READY', 409, { missing });
        if (
          profile.online_until &&
          profile.online_until.getTime() > Date.now() &&
          profile.online_device_id !== ctx.deviceId
        )
          throw new ApiError('HOST_ONLINE_ON_ANOTHER_DEVICE', 409);
      }
      await tx.$executeRaw`UPDATE host_profiles SET voice_enabled=${voice},video_enabled=${video},
        chat_enabled=COALESCE(${body.channels?.chat ?? null},chat_enabled),
        online_until=${online ? new Date(Date.now() + 45_000) : null},online_device_id=${online ? ctx.deviceId : null}::uuid WHERE user_id=${userId}::uuid`;
      return current;
    });
    return this.availability(user, ctx.locale);
  }
  stats(user: UserRecord) {
    this.assertHost(user);
    // No calls or ledger journals exist in this slice; newly activated hosts have zero activity.
    return { today: { diamonds: 0, calls_completed: 0, talk_seconds: 0, missed_calls: 0 } };
  }
}
