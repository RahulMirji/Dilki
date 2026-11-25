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

import { SendOtpRequest } from './send-otp.request.js';

export class DeviceRequest {
  @ApiProperty({ format: 'uuid' }) @IsUUID() id!: string;
  @ApiProperty({ enum: ['ANDROID', 'IOS'] }) @IsIn(['ANDROID', 'IOS']) platform!: string;
  @ApiPropertyOptional({ maxLength: 100 }) @IsOptional() @IsString() @MaxLength(100) model?: string;
  @ApiPropertyOptional({ maxLength: 50 }) @IsOptional() @IsString() @MaxLength(50) os_version?: string;
  @ApiProperty({ maxLength: 40 }) @IsString() @Length(1, 40) app_version!: string;
}
export class VerifyOtpRequest extends SendOtpRequest {
  @ApiProperty({ pattern: '^\\d{6}$' }) @IsString() @Matches(/^\d{6}$/) code!: string;
  @ApiProperty({ type: DeviceRequest })
  @ValidateNested()
  @Type(() => DeviceRequest)
  @IsDefined()
  device!: DeviceRequest;
}
