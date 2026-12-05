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
import { Transform } from 'class-transformer';

export class SendOtpRequest {
  @ApiProperty({ example: '+919876543210', maxLength: 13 })
  @Transform(({ value }) => (typeof value === 'string' ? value.trim() : value))
  @IsString()
  @MaxLength(13)
  phone!: string;
}
