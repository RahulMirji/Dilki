import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  MaxLength,
  ValidateIf,
} from 'class-validator';
export class CreateProfileRequest {
  @ApiProperty({ maxLength: 200 })
  @IsString()
  @MaxLength(200)
  nickname!: string;
  @ApiProperty({ format: 'date' })
  @IsString()
  @Matches(/^\d{4}-\d{2}-\d{2}$/)
  date_of_birth!: string;
  @ApiProperty({ example: 'KA' }) @IsString() @MaxLength(3) state!: string;
  @ApiPropertyOptional({
    type: [String],
    minItems: 1,
    maxItems: 5,
    uniqueItems: true,
    description:
      'Profile Setup collects languages; optional for compatibility with older clients.',
  })
  @ValidateIf((_, value) => value !== undefined)
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(5)
  @ArrayUnique()
  @IsString({ each: true })
  languages?: string[];
  @ApiPropertyOptional({ format: 'uuid' })
  @IsOptional()
  @IsUUID()
  avatar_upload_id?: string;
  @ApiPropertyOptional({ example: 'v1-female-01' })
  @IsOptional()
  @IsString()
  @MaxLength(32)
  avatar_preset_id?: string;
  @ApiPropertyOptional({ maxLength: 10 })
  @IsOptional()
  @IsString()
  @MaxLength(10)
  referral_code?: string;
}
