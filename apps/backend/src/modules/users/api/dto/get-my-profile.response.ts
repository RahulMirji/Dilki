import { ApiProperty } from '@nestjs/swagger';
import { genders, type Gender } from '../../application/ports.js';

/** Account fields available before the separate profile-completion slice. */
export class GetMyProfileResponse {
  @ApiProperty({ format: 'uuid' }) id!: string;
  @ApiProperty({ oneOf: [{ type: 'string', enum: [...genders] }, { type: 'null' }] })
  gender!: Gender | null;
  @ApiProperty({ example: '+91******3210' }) phone_masked!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
  @ApiProperty({ enum: ['USER', 'HOST'] }) role!: string;
  @ApiProperty({ enum: ['ACTIVE', 'BANNED', 'SUSPENDED', 'DELETING', 'UNDERAGE_BLOCKED'] })
  status!: string;
  @ApiProperty({
    enum: ['GENDER', 'ROLE', 'PROFILE', 'LIVE_PHOTO', 'PERMISSIONS', 'HOST_VERIFICATION', 'DONE'],
  })
  onboarding_step!: string;
  @ApiProperty({ format: 'date-time' }) created_at!: string;
}
