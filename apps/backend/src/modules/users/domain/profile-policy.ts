import { ApiError } from '../../../platform/http/api-exception.filter.js';
import {
  profileLanguages,
  profileStates,
} from './profile-options.catalogue.js';
import { validateNickname } from './nickname-policy.js';
import { avatarPresets } from '../../uploads/domain/avatar-policy.js';
import type { CreateProfileRequest } from '../api/dto/create-profile.request.js';

function istDateIso(instant: Date): string {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Kolkata',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(instant);
  const part = (type: string) => parts.find((p) => p.type === type)!.value;
  return `${part('year')}-${part('month')}-${part('day')}`;
}

export function validateProfile(
  input: CreateProfileRequest,
  today = new Date(),
) {
  const nickname = validateNickname(input.nickname);
  const date = new Date(input.date_of_birth + 'T00:00:00.000Z');
  const now = istDateIso(today);
  if (
    !Number.isFinite(date.getTime()) ||
    date.toISOString().slice(0, 10) !== input.date_of_birth ||
    input.date_of_birth >= now
  )
    throw new ApiError('PROFILE_DOB_INVALID', 422);
  let age = Number(now.slice(0, 4)) - date.getUTCFullYear();
  if (now.slice(5) < input.date_of_birth.slice(5)) age--;
  if (age > 100) throw new ApiError('PROFILE_DOB_INVALID', 422);
  if (!profileStates.some((row) => row.code === input.state))
    throw new ApiError('PROFILE_STATE_INVALID', 422);
  if (
    input.languages !== undefined &&
    (input.languages.length < 1 ||
      input.languages.length > 5 ||
      new Set(input.languages).size !== input.languages.length ||
      input.languages.some(
        (code) => !profileLanguages.some((row) => row.code === code),
      ))
  )
    throw new ApiError('PROFILE_LANGUAGES_INVALID', 422);
  if (
    (input.avatar_upload_id && input.avatar_preset_id) ||
    (input.avatar_preset_id &&
      !avatarPresets.some((row) => row.id === input.avatar_preset_id))
  )
    throw new ApiError('PROFILE_AVATAR_INVALID', 422);
  return { ...input, nickname, age };
}
