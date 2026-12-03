import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsISO8601, IsOptional, IsString, MaxLength } from 'class-validator';

export const feedCategories = [
  'POPULAR',
  'NEW',
  'VIDEO',
  'AUDIO',
  'NEARBY',
] as const;

export class ListHostsRequest {
  @ApiPropertyOptional({ type: String, format: 'date-time', description: 'Return up to five currently online hosts who went online after this server timestamp.' })
  @IsOptional()
  @IsISO8601({ strict: true })
  @MaxLength(35)
  recent_since?: string;

  @ApiPropertyOptional({ enum: [...feedCategories] })
  @IsOptional()
  @IsIn([...feedCategories])
  category?: string;

  @ApiPropertyOptional({ enum: ['VIDEO', 'VOICE'] })
  @IsOptional()
  @IsIn(['VIDEO', 'VOICE'])
  mode?: string;

  @ApiPropertyOptional({ maxLength: 100 })
  @IsOptional()
  @IsString()
  @MaxLength(100)
  languages?: string;

  @ApiPropertyOptional({ maxLength: 200 })
  @IsOptional()
  @IsString()
  @MaxLength(200)
  cursor?: string;
}

export class GetHostsPresenceRequest {
  @ApiPropertyOptional({ maxLength: 2000 })
  @IsOptional()
  @IsString()
  @MaxLength(2000)
  ids?: string;
}
