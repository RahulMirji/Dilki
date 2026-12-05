import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsString, MaxLength, Matches, ValidateIf } from 'class-validator';

export const historyStatuses = ['ANSWERED', 'MISSED', 'REJECTED', 'CANCELLED', 'FAILED', 'INTERRUPTED', 'UNAVAILABLE'] as const;
export class HostCallsQuery {
  @ApiPropertyOptional({ enum: historyStatuses })
  @ValidateIf((_, v) => v !== undefined) @IsIn(historyStatuses) status?: string;
  @ApiPropertyOptional({ pattern: '^\\d{4}-\\d{2}-\\d{2}$' })
  @ValidateIf((_, v) => v !== undefined) @Matches(/^\d{4}-\d{2}-\d{2}$/) from?: string;
  @ApiPropertyOptional({ pattern: '^\\d{4}-\\d{2}-\\d{2}$' })
  @ValidateIf((_, v) => v !== undefined) @Matches(/^\d{4}-\d{2}-\d{2}$/) to?: string;
  @ApiPropertyOptional()
  @ValidateIf((_, v) => v !== undefined) @IsString() @MaxLength(1000) cursor?: string;
}
class HistoryCaller {
  @ApiProperty() name!: string;
  @ApiProperty({ type: String, nullable: true }) photo_url!: string | null;
}
export class HostCallHistoryItem {
  @ApiProperty({ format: 'uuid' }) id!: string;
  @ApiProperty({ type: HistoryCaller }) caller!: HistoryCaller;
  @ApiProperty({ format: 'date-time' }) started_at!: string;
  @ApiProperty({ type: String, format: 'date-time', nullable: true }) connected_at!: string | null;
  @ApiProperty({ format: 'date-time' }) ended_at!: string;
  @ApiProperty({ enum: ['VOICE', 'VIDEO'] }) kind!: string;
  @ApiProperty({ enum: historyStatuses }) status!: string;
  @ApiProperty() end_reason!: string;
  @ApiProperty({ type: 'integer' }) duration_seconds!: number;
  @ApiProperty() earnings_available!: boolean;
  @ApiPropertyOptional({type:String,nullable:true}) earnings_currency?:string|null;
  @ApiPropertyOptional({type:Number,nullable:true}) earnings_paise?:number|null;
  @ApiProperty({ type: 'integer', nullable: true }) earned!: number | null;
  @ApiProperty({ type: 'integer', nullable: true }) gross!: number | null;
  @ApiProperty({ type: 'integer', nullable: true }) commission_percent!: number | null;
  @ApiProperty({ type: 'integer', nullable: true }) commission!: number | null;
  @ApiProperty({ type: 'integer', nullable: true }) net!: number | null;
}
export class HostCallHistoryResponse {
  @ApiProperty({ type: [HostCallHistoryItem] }) items!: HostCallHistoryItem[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
