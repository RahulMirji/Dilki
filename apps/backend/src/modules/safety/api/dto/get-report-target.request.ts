import { ApiProperty } from '@nestjs/swagger';
import { IsIn, IsUUID } from 'class-validator';
import { reportContexts } from './create-report.request.js';

export class GetReportTargetRequest {
  @ApiProperty({ enum: [...reportContexts] })
  @IsIn([...reportContexts])
  context!: string;

  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  id!: string;
}
