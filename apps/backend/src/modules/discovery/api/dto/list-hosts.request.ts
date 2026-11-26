import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, IsString, MaxLength } from 'class-validator';

export const feedCategories = [
  'POPULAR',
  'NEW',
  'VIDEO',
  'AUDIO',
  'NEARBY',
] as const;

export class ListHostsRequest {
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
