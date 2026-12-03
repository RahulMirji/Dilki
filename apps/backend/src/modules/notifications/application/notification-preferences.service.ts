import { Inject, Injectable } from '@nestjs/common';
import type { Prisma } from '@prisma/client';
import { Database } from '../../../platform/database/prisma.service.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { assertPostOnboardingAccess } from '../../../platform/auth/onboarding-access.js';
import type { UserRecord } from '../../auth/application/ports.js';
import {
  activeLock,
  catalogue,
  quietTimezone,
  resolve,
  timePattern,
  type Role,
} from '../domain/notification-catalogue.js';
import type { UpdateNotificationPreferencesRequest } from '../api/dto/notification-preferences.dto.js';

interface Row {
  categories: Record<string, unknown>;
  quiet_from: string | null;
  quiet_to: string | null;
  quiet_timezone: string | null;
}

@Injectable()
export class NotificationPreferencesService {
  constructor(@Inject(Database) private readonly db: Database) {}

  private role(user: UserRecord): Role {
    return user.role === 'HOST' ? 'HOST' : 'USER';
  }

  /** Reads the host's live availability; it is an input here, never changed by this module. */
  private async hostOnline(tx: Prisma.TransactionClient | Database, user: UserRecord) {
    if (user.role !== 'HOST') return false;
    const [row] = await tx.$queryRaw<{ online: boolean }[]>`SELECT
      COALESCE((SELECT online FROM discovery_hosts WHERE id=${user.id}::uuid),false) AS online`;
    return row?.online ?? false;
  }

  private present(role: Role, row: Row | undefined, online: boolean) {
    return {
      groups: resolve(role, row?.categories ?? {}, online),
      presence_frequency: null,
      quiet_hours:
        row?.quiet_from && row.quiet_to
          ? { from: row.quiet_from, to: row.quiet_to, timezone: row.quiet_timezone ?? quietTimezone }
          : null,
    };
  }

  private async read(tx: Prisma.TransactionClient | Database, userId: string) {
    const [row] = await tx.$queryRaw<Row[]>`SELECT categories,quiet_from,quiet_to,quiet_timezone
      FROM notification_preferences WHERE user_id=${userId}::uuid`;
    return row;
  }

  async get(user: UserRecord) {
    assertPostOnboardingAccess(user);
    const [row, online] = await Promise.all([this.read(this.db, user.id), this.hostOnline(this.db, user)]);
    return this.present(this.role(user), row, online);
  }

  /**
   * Merges the sent fields into what is saved. Category writes use one atomic jsonb merge, so two
   * devices changing different categories at once both keep their change; the same category from
   * two devices is last write wins. The answer is the saved state after this write.
   */
  async update(user: UserRecord, body: UpdateNotificationPreferencesRequest) {
    assertPostOnboardingAccess(user);
    const role = this.role(user);
    const categories = this.validateCategories(role, body.categories);
    const quiet = this.validateQuiet(body.quiet_hours);
    if (!Object.keys(categories).length && quiet === undefined)
      throw new ApiError('VALIDATION_FAILED', 422, { fields: [{ path: 'body', code: 'EMPTY' }] });

    return this.db.$transaction(async (tx) => {
      // Availability writes acquire the account first. Serialize the lock decision with Go
      // Online/Offline, including the background lease, before changing a saved preference.
      await tx.$queryRaw`SELECT id FROM users WHERE id=${user.id}::uuid FOR UPDATE`;
      const online = await this.hostOnline(tx, user);
      for (const key of Object.keys(categories)) {
        const definition = catalogue(role).find((item) => item.key === key)!;
        const lock = activeLock(definition, online);
        if (lock) throw new ApiError('NOTIFICATION_PREFERENCE_LOCKED', 409, { key, lock });
      }
      const json = JSON.stringify(categories);
      if (quiet === undefined) {
        await tx.$executeRaw`INSERT INTO notification_preferences(user_id,categories)
          VALUES (${user.id}::uuid,${json}::jsonb)
          ON CONFLICT (user_id) DO UPDATE SET categories=notification_preferences.categories||EXCLUDED.categories,
            updated_at=now()`;
      } else {
        const [from, to, zone] = quiet ? [quiet.from, quiet.to, quietTimezone] : [null, null, null];
        await tx.$executeRaw`INSERT INTO notification_preferences(user_id,categories,quiet_from,quiet_to,quiet_timezone)
          VALUES (${user.id}::uuid,${json}::jsonb,${from},${to},${zone})
          ON CONFLICT (user_id) DO UPDATE SET categories=notification_preferences.categories||EXCLUDED.categories,
            quiet_from=EXCLUDED.quiet_from,quiet_to=EXCLUDED.quiet_to,quiet_timezone=EXCLUDED.quiet_timezone,
            updated_at=now()`;
      }
      return this.present(role, await this.read(tx, user.id), online);
    });
  }

  private validateCategories(role: Role, raw: unknown): Record<string, boolean> {
    if (raw === undefined) return {};
    if (raw === null || typeof raw !== 'object' || Array.isArray(raw))
      throw new ApiError('VALIDATION_FAILED', 422, { fields: [{ path: 'categories', code: 'INVALID' }] });
    const out: Record<string, boolean> = {};
    for (const [key, value] of Object.entries(raw as Record<string, unknown>)) {
      if (typeof value !== 'boolean')
        throw new ApiError('VALIDATION_FAILED', 422, { fields: [{ path: `categories.${key}`, code: 'INVALID' }] });
      if (!catalogue(role).some((item) => item.key === key))
        throw new ApiError('NOTIFICATION_PREFERENCE_UNKNOWN', 422, { key });
      out[key] = value;
    }
    return out;
  }

  /** undefined: not sent. null: turn quiet hours off. */
  private validateQuiet(raw: UpdateNotificationPreferencesRequest['quiet_hours']) {
    if (raw === undefined) return undefined;
    if (raw === null) return null;
    if (!timePattern.test(raw.from) || !timePattern.test(raw.to))
      throw new ApiError('VALIDATION_FAILED', 422, { fields: [{ path: 'quiet_hours', code: 'INVALID_TIME' }] });
    // A window from a time to the same time would be empty or the whole day; neither is meaningful.
    if (raw.from === raw.to) throw new ApiError('QUIET_HOURS_EMPTY', 422);
    if (raw.timezone !== undefined && raw.timezone !== quietTimezone)
      throw new ApiError('VALIDATION_FAILED', 422, { fields: [{ path: 'quiet_hours.timezone', code: 'UNSUPPORTED' }] });
    return { from: raw.from, to: raw.to };
  }
}
