import type { ClientContext, UserRecord } from '../../auth/application/ports.js';

export const legalTypes = ['terms', 'privacy', 'community_guidelines', 'host_terms'] as const;
export type LegalType = (typeof legalTypes)[number];
export const legalLanguages = ['en', 'hi', 'kn', 'ta', 'te'] as const;
export type LegalBlock =
  | { type: 'heading' | 'paragraph'; text: string }
  | { type: 'list'; items: string[] };

export interface LegalDocument {
  type: LegalType;
  version: string;
  locale: string;
  title: string;
  effective_date: string;
  published_at: string;
  blocks: LegalBlock[];
}

export abstract class LegalRepository {
  abstract document(type: LegalType, language: string): Promise<LegalDocument>;
  abstract accept(
    type: LegalType,
    version: string,
    userId: string,
    sessionId: string,
    ctx: ClientContext,
  ): Promise<UserRecord>;
}
