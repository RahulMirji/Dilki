import { Inject, Injectable } from '@nestjs/common';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { preferredLanguage } from '../../../platform/http/accept-language.js';
import { LegalRepository, legalTypes, legalLanguages, type LegalType } from './ports.js';

@Injectable()
export class GetLegalDocumentUseCase {
  constructor(@Inject(LegalRepository) private readonly documents: LegalRepository) {}
  execute(type: string, lang: string | undefined, acceptLanguage: string | undefined) {
    if (!legalTypes.includes(type as LegalType)) throw new ApiError('LEGAL_NOT_FOUND', 404);
    const language = lang ?? preferredLanguage(acceptLanguage, legalLanguages, 'en');
    return this.documents.document(type as LegalType, language);
  }
}
