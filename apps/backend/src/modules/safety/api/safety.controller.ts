import { Body, Controller, Get, Headers, HttpCode, Inject, Post, Query, Req } from '@nestjs/common';
import { ApiBearerAuth, ApiHeader, ApiOkResponse, ApiOperation, ApiTags } from '@nestjs/swagger';
import { isUUID } from 'class-validator';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import type { AuthenticatedRequest } from '../../../platform/http/client-context.js';
import { ReportsService } from '../application/reports.service.js';
import { CreateReportRequest } from './dto/create-report.request.js';
import { CreateReportResponse, GetReportTargetResponse } from './dto/create-report.response.js';
import { GetReportTargetRequest } from './dto/get-report-target.request.js';

@ApiTags('safety')
@ApiBearerAuth()
@Controller('reports')
export class SafetyController {
  constructor(@Inject(ReportsService) private readonly reports: ReportsService) {}

  @Get('target')
  @ApiOperation({
    operationId: 'reportsGetTarget',
    description: 'Resolve the reported host profile or the other participant of an authenticated account\'s call. CHAT is unavailable.',
  })
  @ApiOkResponse({ type: GetReportTargetResponse })
  target(@Query() query: GetReportTargetRequest, @Req() request: AuthenticatedRequest) {
    return this.reports.target(request.principal.user, query.context, query.id);
  }

  @Post()
  @HttpCode(200)
  @ApiOperation({
    operationId: 'reportsCreate',
    description:
      'File a text report and block the person in one step. A retry with the same Idempotency-Key returns the same case; the same key with a different report is a 409.',
  })
  @ApiHeader({ name: 'Idempotency-Key', required: true, schema: { type: 'string', format: 'uuid' } })
  @ApiOkResponse({ type: CreateReportResponse })
  create(
    @Body() body: CreateReportRequest,
    @Headers('idempotency-key') key: string | undefined,
    @Req() request: AuthenticatedRequest,
  ): Promise<CreateReportResponse> {
    if (typeof key !== 'string' || !isUUID(key))
      throw new ApiError('VALIDATION_FAILED', 422, { fields: [{ path: 'headers', code: 'IDEMPOTENCY_KEY_REQUIRED' }] });
    return this.reports.create(request.principal.user, body, key.toLowerCase());
  }
}
