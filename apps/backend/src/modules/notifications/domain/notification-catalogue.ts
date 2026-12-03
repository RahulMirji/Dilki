/**
 * Which notification categories each role sees, their defaults and their locks. The server is
 * the source of truth; screen 60 draws whatever this returns.
 *
 * Presence alerts (favourite hosts coming online) and their frequency are not in the launch scope,
 * so they are not offered. Adding a category here gives every account its default without
 * touching saved rows, because only explicit choices are stored.
 */
export type Role = 'USER' | 'HOST';
export type GroupKind = 'HOST_ALERTS' | 'OTHER';
export type Lock = 'ONLINE' | 'SECURITY';

export interface CategoryDefinition {
  key: string;
  group: GroupKind;
  default: boolean;
  /** SECURITY: always on. ONLINE: on and locked while the host is online. */
  lock?: Lock;
}

const userCategories: CategoryDefinition[] = [
  { key: 'chat_messages', group: 'OTHER', default: true },
  { key: 'offers', group: 'OTHER', default: false },
  { key: 'payments', group: 'OTHER', default: true },
  { key: 'account_safety', group: 'OTHER', default: true, lock: 'SECURITY' },
];

const hostCategories: CategoryDefinition[] = [
  { key: 'incoming_calls', group: 'HOST_ALERTS', default: true, lock: 'ONLINE' },
  { key: 'chat_requests', group: 'HOST_ALERTS', default: true },
  { key: 'payouts_kyc', group: 'HOST_ALERTS', default: true, lock: 'SECURITY' },
  { key: 'chat_messages', group: 'OTHER', default: true },
  { key: 'account_safety', group: 'OTHER', default: true, lock: 'SECURITY' },
];

const groupOrder: GroupKind[] = ['HOST_ALERTS', 'OTHER'];

export function catalogue(role: Role): CategoryDefinition[] {
  return role === 'HOST' ? hostCategories : userCategories;
}

export interface ResolvedCategory {
  key: string;
  enabled: boolean;
  lock: Lock | null;
}

/** The effective value of every category for this account, in display groups. */
export function resolve(role: Role, saved: Record<string, unknown>, hostOnline: boolean) {
  const definitions = catalogue(role);
  return groupOrder
    .map((kind) => ({
      kind,
      categories: definitions
        .filter((definition) => definition.group === kind)
        .map((definition): ResolvedCategory => {
          const lock = activeLock(definition, hostOnline);
          const stored = saved[definition.key];
          return {
            key: definition.key,
            enabled: lock ? true : typeof stored === 'boolean' ? stored : definition.default,
            lock,
          };
        }),
    }))
    .filter((group) => group.categories.length > 0);
}

export function activeLock(definition: CategoryDefinition, hostOnline: boolean): Lock | null {
  if (definition.lock === 'SECURITY') return 'SECURITY';
  if (definition.lock === 'ONLINE' && hostOnline) return 'ONLINE';
  return null;
}

/** "HH:MM" on a 24-hour clock. */
export const timePattern = /^([01]\d|2[0-3]):[0-5]\d$/;
/** The only timezone the app offers today; stored so a later change cannot reinterpret old windows. */
export const quietTimezone = 'Asia/Kolkata';
