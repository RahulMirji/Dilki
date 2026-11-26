import { ApiProperty } from '@nestjs/swagger';
import { genders, type Gender } from '../../application/ports.js';

/** Account fields available before the separate profile-completion slice. */
export class GetMyProfileResponse {
  @ApiProperty({ format: 'uuid' }) id!: string;
  @ApiProperty({
    oneOf: [{ type: 'string', enum: [...genders] }, { type: 'null' }],
  })
  gender!: Gender | null;
  @ApiProperty({ example: '+91******3210' }) phone_masked!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
  @ApiProperty({ type: String, format: 'date', nullable: true })
  date_of_birth!: string | null;
  @ApiProperty({ type: String, nullable: true }) state!: string | null;
  @ApiProperty({ type: [String] }) languages!: string[];
  @ApiProperty({
    oneOf: [{ type: 'string', enum: ['USER', 'HOST'] }, { type: 'null' }],
  })
  intended_role!: string | null;
  @ApiProperty({ type: String, format: 'uuid', nullable: true })
  avatar_upload_id!: string | null;
  @ApiProperty({ type: String, nullable: true }) avatar_preset_id!:
    | string
    | null;
  @ApiProperty({ enum: ['USER', 'HOST'] }) role!: string;
  @ApiProperty({
    enum: ['ACTIVE', 'BANNED', 'SUSPENDED', 'DELETING', 'UNDERAGE_BLOCKED'],
  })
  status!: string;
  @ApiProperty({
    enum: [
      'GENDER',
      'ROLE',
      'PROFILE',
      'LIVE_PHOTO',
      'PERMISSIONS',
      'HOST_VERIFICATION',
      'DONE',
    ],
  })
  onboarding_step!: string;
  @ApiProperty({ format: 'date-time' }) created_at!: string;
}
