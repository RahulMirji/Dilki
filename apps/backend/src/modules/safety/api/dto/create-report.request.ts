import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  IsArray,
  IsDefined,
  IsIn,
  IsOptional,
  IsString,
  IsUUID,
  MaxLength,
  ValidateIf,
  ValidateNested,
} from 'class-validator';

export const reportReasons = ['NUDITY', 'HARASSMENT', 'UNDERAGE', 'FRAUD', 'IMPERSONATION'] as const;
export const reportContexts = ['PROFILE', 'CALL', 'CHAT'] as const;

export class ReportContextRequest {
  @ApiProperty({ enum: [...reportContexts], description: 'PROFILE and participant-authorized CALL contexts are accepted. CHAT is unavailable.' })
  @IsIn([...reportContexts])
  kind!: string;

  @ApiProperty({ format: 'uuid', description: 'For PROFILE, the reported account. For CALL, the call record.' })
  @IsUUID()
  id!: string;
}

export class CreateReportRequest {
  @ApiProperty({ format: 'uuid' })
  @IsUUID()
  target_id!: string;

  @ApiProperty({ enum: [...reportReasons] })
  @IsIn([...reportReasons])
  reason!: string;

  @ApiPropertyOptional({ type: String, nullable: true, description: 'Up to 500 characters; blank is saved as no comment.' })
  @ValidateIf((_, value) => value !== undefined && value !== null)
  @IsString()
  @MaxLength(4000)
  comment?: string | null;

  @ApiProperty({ type: ReportContextRequest })
  @IsDefined()
  @ValidateNested()
  @Type(() => ReportContextRequest)
  context!: ReportContextRequest;

  @ApiPropertyOptional({
    type: [String],
    maxItems: 0,
    description: 'Evidence uploads are not available yet; a non-empty list is rejected.',
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(1)
  @IsUUID('all', { each: true })
  evidence_asset_ids?: string[];
}
