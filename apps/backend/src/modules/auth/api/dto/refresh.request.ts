import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  IsString,
  IsUUID,
  IsIn,
  IsOptional,
  MaxLength,
  Length,
  Matches,
  ValidateNested,
  IsDefined,
} from 'class-validator';
import { Type } from 'class-transformer';

export class RefreshRequest {
  @ApiProperty({ minLength: 20, maxLength: 512 }) @IsString() @Length(20, 512) refresh_token!: string;
}
