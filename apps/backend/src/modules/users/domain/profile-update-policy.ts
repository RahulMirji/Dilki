import { ApiError } from "../../../platform/http/api-exception.filter.js";
import type { UpdateMyProfileRequest } from "../api/dto/update-my-profile.request.js";
import { validateNickname } from "./nickname-policy.js";
import {
  profileLanguages,
  profileLanguageRules,
  profileStates,
} from "./profile-options.catalogue.js";

export function validateProfileUpdate(
  input: UpdateMyProfileRequest,
  role: string,
) {
  const nickname =
    input.nickname === undefined ? undefined : validateNickname(input.nickname);
  if (
    input.state !== undefined &&
    !profileStates.some((row) => row.code === input.state)
  )
    throw new ApiError("PROFILE_STATE_INVALID", 422);
  if (input.languages !== undefined) {
    const rules = profileLanguageRules(role);
    if (
      input.languages.length < rules.min ||
      input.languages.length > rules.max ||
      new Set(input.languages).size !== input.languages.length ||
      input.languages.some(
        (code) => !profileLanguages.some((row) => row.code === code),
      )
    )
      throw new ApiError("PROFILE_LANGUAGES_INVALID", 422);
  }
  return { ...input, nickname };
}
