import { Injectable } from '@nestjs/common';
import {
  profileLanguages,
  profileLocales,
  profileRules,
  profileStates,
  type ProfileLocale,
} from '../domain/profile-options.catalogue.js';

/** Follows the existing app language contract: first language, regional prefix, then English. */
export function profileLocale(header: string | undefined): ProfileLocale {
  const preferred = header?.split(',')[0]?.trim().split(/[-_;]/)[0]?.toLowerCase();
  return profileLocales.includes(preferred as ProfileLocale) ? (preferred as ProfileLocale) : 'en';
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
