import { Inject, Injectable } from "@nestjs/common";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import {
  avatarPolicy,
  avatarPresets,
} from "../../uploads/domain/avatar-policy.js";
import { preferredLanguage } from "../../../platform/http/accept-language.js";
import {
  profileLanguages,
  profileLanguageRules,
  profileLocales,
  profileRules,
  profileStates,
  type ProfileLocale,
} from "../domain/profile-options.catalogue.js";

/** Use weighted supported languages and regional prefixes, falling back to English. */
export function profileLocale(header: string | undefined): ProfileLocale {
  return preferredLanguage(header, profileLocales, "en");
}

@Injectable()
export class GetProfileOptionsUseCase {
  constructor(
    @Inject(StorageProvider) private readonly storage: StorageProvider,
  ) {}
  execute(
    acceptLanguage?: string,
    gender: "MALE" | "FEMALE" | null = null,
    role = "USER",
  ) {
    const locale = profileLocale(acceptLanguage);
    return {
      locale,
      options: {
        nickname: { ...profileRules.nickname },
        avatar: {
          gender,
          max_dimension: avatarPolicy.maxDimension,
          max_bytes: avatarPolicy.maxOutputBytes,
          max_input_bytes: avatarPolicy.maxInputBytes,
          presets: avatarPresets
            .filter((preset) => preset.gender === gender)
            .map((preset) => ({
              ...preset,
              url: this.storage.publicUrl(`presets/${preset.id}.webp`),
            })),
        },
        date_of_birth: { ...profileRules.date_of_birth },
        languages: {
          ...profileLanguageRules(role),
          options: profileLanguages.map((row) => ({
            code: row.code,
            name: row.names[locale],
          })),
        },
        states: profileStates.map((row) => ({
          code: row.code,
          name: row.names[locale],
        })),
      },
    };
  }
}
