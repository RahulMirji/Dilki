import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, IsString, IsUUID, Length, MaxLength } from 'class-validator';
export class UpsertDeviceRequest {
  @ApiProperty({ format: 'uuid' }) @IsUUID() device_id!: string;
  @ApiProperty({ enum: ['ANDROID', 'IOS'] }) @IsIn(['ANDROID', 'IOS']) platform!: string;
  @ApiProperty() @IsString() @Length(1, 40) app_version!: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(4096) push_token?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(4096) voip_token?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(50) os_version?: string;
  @ApiPropertyOptional() @IsOptional() @IsIn(['en', 'hi', 'kn', 'ta', 'te']) locale?: string;
}
