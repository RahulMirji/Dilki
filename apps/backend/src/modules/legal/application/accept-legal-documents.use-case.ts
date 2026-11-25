import { Inject, Injectable } from '@nestjs/common';
import { sessionView } from '../../auth/application/get-session.use-case.js';
import type { ClientContext } from '../../auth/application/ports.js';
import { LegalRepository, type LegalType } from './ports.js';

@Injectable()
export class AcceptLegalDocumentsUseCase {
  constructor(@Inject(LegalRepository) private readonly documents: LegalRepository) {}
  async execute(
    type: LegalType,
    version: string,
    userId: string,
    sessionId: string,
    ctx: ClientContext,
  ) {
    const user = await this.documents.accept(type, version, userId, sessionId, ctx);
    return { session: sessionView(user) };
  }
}
