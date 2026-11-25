import type { ClientContext, UserRecord } from '../../auth/application/ports.js';

export const genders = ['MALE', 'FEMALE'] as const;
export type Gender = (typeof genders)[number];
export interface MyAccount extends UserRecord {
  gender: Gender | null;
  phone_e164: string;
  created_at: Date;
}

export abstract class UsersRepository {
  abstract mine(userId: string): Promise<MyAccount>;
  abstract setGender(
    userId: string,
    sessionId: string,
    gender: Gender,
    ctx: ClientContext,
  ): Promise<UserRecord>;
}
