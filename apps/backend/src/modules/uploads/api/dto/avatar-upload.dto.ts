import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  Equals,
  IsIn,
  IsInt,
  IsString,
  Matches,
  Max,
  Min,
} from 'class-validator';
import { avatarPolicy } from '../../domain/avatar-policy.js';
export class SignAvatarUploadRequest {
  @ApiProperty({ enum: ['AVATAR'] }) @Equals('AVATAR') purpose!: 'AVATAR';
  @ApiProperty({ enum: [...avatarPolicy.types] })
  @IsIn(avatarPolicy.types)
  content_type!: string;
  @ApiProperty({ minimum: 1, maximum: 5000000, type: 'integer' })
  @IsInt()
  @Min(1)
  @Max(5000000)
  size_bytes!: number;
  @ApiProperty({ pattern: '^[a-f0-9]{64}$' })
  @IsString()
  @Matches(/^[a-f0-9]{64}$/)
  sha256!: string;
}
export class SignAvatarUploadResponse {
  @ApiProperty({ format: 'uuid' }) upload_id!: string;
  @ApiProperty({ enum: ['PUT'] }) method!: string;
  @ApiProperty() url!: string;
  @ApiProperty({ type: 'object', additionalProperties: { type: 'string' } })
  headers!: Record<string, string>;
  @ApiProperty({ type: 'integer' }) expires_in!: number;
  @ApiProperty({ format: 'date-time' }) expires_at!: string;
}
export class AvatarUploadResponse {
  @ApiProperty({ format: 'uuid' }) upload_id!: string;
  @ApiProperty({
    enum: [
      'PENDING_UPLOAD',
      'UPLOADED',
      'SCANNING',
      'APPROVED',
      'REJECTED',
      'NEEDS_REVIEW',
      'DELETED',
    ],
  })
  status!: string;
  @ApiProperty({ type: String, nullable: true }) url!: string | null;
  @ApiProperty({ type: String, nullable: true }) reason_code!: string | null;
}
