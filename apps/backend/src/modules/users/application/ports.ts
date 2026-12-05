import type {
  ClientContext,
  UserRecord,
} from '../../auth/application/ports.js';

export const genders = ['MALE', 'FEMALE'] as const;
export type Gender = (typeof genders)[number];
export interface MyAccount extends UserRecord {
  gender: Gender | null;
  phone_e164: string;
  created_at: Date;
  date_of_birth: Date | null;
  state: string | null;
  languages: string[];
  intended_role: string | null;
  avatar_asset_id: string | null;
  avatar_preset_id: string | null;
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
