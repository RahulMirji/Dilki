import { Injectable } from '@nestjs/common';
import { preferredLanguage } from '../../../platform/http/accept-language.js';
import {
  profileLanguages,
  profileLocales,
  profileRules,
  profileStates,
  type ProfileLocale,
} from '../domain/profile-options.catalogue.js';

/** Use weighted supported languages and regional prefixes, falling back to English. */
export function profileLocale(header: string | undefined): ProfileLocale {
  return preferredLanguage(header, profileLocales, 'en');
}

@Injectable()
export class GetProfileOptionsUseCase {
  execute(acceptLanguage?: string) {
    const locale = profileLocale(acceptLanguage);
    return {
      locale,
      options: {
        nickname: { ...profileRules.nickname },
        date_of_birth: { ...profileRules.date_of_birth },
        languages: {
          ...profileRules.languages,
          options: profileLanguages.map((row) => ({ code: row.code, name: row.names[locale] })),
        },
        states: profileStates.map((row) => ({ code: row.code, name: row.names[locale] })),
      },
    };
  }
}
