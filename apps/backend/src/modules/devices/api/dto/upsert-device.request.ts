import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, IsOptional, IsString, IsUUID, Length, MaxLength, MinLength } from 'class-validator';
export class UpsertDeviceRequest {
  @ApiProperty({ format: 'uuid' }) @IsUUID() device_id!: string;
  @ApiProperty({ enum: ['ANDROID', 'IOS'] }) @IsIn(['ANDROID', 'IOS']) platform!: string;
  @ApiProperty() @IsString() @Length(1, 40) app_version!: string;
  @ApiPropertyOptional({ type: String, nullable: true, description: 'FCM token; null revokes it, omission preserves it.' })
  @IsOptional() @IsString() @MinLength(1) @MaxLength(4096) push_token?: string | null;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(4096) voip_token?: string;
  @ApiPropertyOptional() @IsOptional() @IsString() @MaxLength(50) os_version?: string;
  @ApiPropertyOptional() @IsOptional() @IsIn(['en', 'hi', 'kn', 'ta', 'te']) locale?: string;
}
