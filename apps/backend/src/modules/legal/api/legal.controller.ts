import {
  Body,
  Controller,
  Get,
  Inject,
  Param,
  Post,
  Query,
  Req,
  Res,
  HttpCode,
} from '@nestjs/common';
import {
  ApiBearerAuth,
  ApiNotModifiedResponse,
  ApiOkResponse,
  ApiOperation,
  ApiParam,
  ApiTags,
} from '@nestjs/swagger';
import { createHash } from 'node:crypto';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { Public } from '../../../platform/auth/public-routes.js';
import { clientContext, type AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { GetLegalDocumentUseCase } from '../application/get-legal-document.use-case.js';
import { AcceptLegalDocumentsUseCase } from '../application/accept-legal-documents.use-case.js';
import { GetLegalDocumentRequest } from './dto/get-legal-document.request.js';
import { AcceptLegalDocumentsRequest } from './dto/accept-legal-documents.request.js';
import { GetLegalDocumentResponse } from './dto/get-legal-document.response.js';
import { AcceptLegalDocumentsResponse } from './dto/accept-legal-documents.response.js';

@ApiTags('legal')
@Controller('legal')
export class LegalController {
  constructor(
    @Inject(GetLegalDocumentUseCase) private readonly getDocument: GetLegalDocumentUseCase,
    @Inject(AcceptLegalDocumentsUseCase)
    private readonly acceptDocuments: AcceptLegalDocumentsUseCase,
  ) {}

  @Public()
  @Get(':type')
  @ApiParam({ name: 'type', enum: ['terms', 'privacy', 'community_guidelines'] })
  @ApiOperation({ operationId: 'legalGetDocument' })
  @ApiOkResponse({ type: GetLegalDocumentResponse })
  @ApiNotModifiedResponse({ description: 'The published document representation has not changed.' })
  async document(
    @Param('type') type: string,
    @Query() query: GetLegalDocumentRequest,
    @Req() request: FastifyRequest,
    @Res({ passthrough: true }) reply: FastifyReply,
  ) {
    const document = await this.getDocument.execute(
      type,
      query.lang,
      request.headers['accept-language'],
    );
    const etag = `"${createHash('sha256').update(JSON.stringify(document)).digest('hex')}"`;
    reply
      .header('ETag', etag)
      .header('Cache-Control', 'public, max-age=60, must-revalidate')
      .header('Vary', 'Accept-Language, Origin');
    const matched = request.headers['if-none-match']
      ?.split(',')
      .some((value) => value.trim() === '*' || value.trim().replace(/^W\//, '') === etag);
    if (matched) {
      reply.code(304);
      return;
    }
    return document;
  }

  @Post('accept')
  @HttpCode(200)
  @ApiBearerAuth()
  @ApiOperation({ operationId: 'legalAcceptDocuments' })
  @ApiOkResponse({ type: AcceptLegalDocumentsResponse })
  accept(@Body() body: AcceptLegalDocumentsRequest, @Req() request: AuthenticatedRequest) {
    return this.acceptDocuments.execute(
      body.type,
      body.version,
      request.principal.user.id,
      request.principal.session.id,
      clientContext(request),
    );
  }
}
