import { Module } from '@nestjs/common';
import { AuthModule } from '../auth/auth.module.js';
import { LegalController } from './api/legal.controller.js';
import { LegalRepository } from './application/ports.js';
import { GetLegalDocumentUseCase } from './application/get-legal-document.use-case.js';
import { AcceptLegalDocumentsUseCase } from './application/accept-legal-documents.use-case.js';
import { PrismaLegalRepository } from './infrastructure/prisma-legal.repository.js';

@Module({
  imports: [AuthModule],
  controllers: [LegalController],
  providers: [
    { provide: LegalRepository, useClass: PrismaLegalRepository },
    GetLegalDocumentUseCase,
    AcceptLegalDocumentsUseCase,
  ],
  exports: [LegalRepository],
})
export class LegalModule {}
