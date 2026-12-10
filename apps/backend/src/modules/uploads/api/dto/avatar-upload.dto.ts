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
  @ApiProperty({ enum: ['AVATAR','HOST_VERIFICATION_VIDEO','KYC_DOCUMENT'] }) @IsIn(['AVATAR','HOST_VERIFICATION_VIDEO','KYC_DOCUMENT']) purpose!: 'AVATAR' | 'HOST_VERIFICATION_VIDEO' | 'KYC_DOCUMENT';
  @ApiProperty({ enum: [...avatarPolicy.types,'video/mp4'] })
  @IsIn([...avatarPolicy.types,'video/mp4'])
  content_type!: string;
  @ApiProperty({ minimum: 1, maximum: 15000000, type: 'integer' })
  @IsInt()
  @Min(1)
  @Max(15000000)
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
