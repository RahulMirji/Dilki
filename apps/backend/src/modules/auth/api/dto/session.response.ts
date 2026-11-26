import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
export class SessionStateResponse {
  @ApiProperty({
    enum: ['ACTIVE', 'SUSPENDED', 'BANNED', 'DELETING', 'UNDERAGE_BLOCKED'],
  })
  status!: string;
  @ApiProperty({ enum: ['USER', 'HOST'] }) role!: string;
  @ApiPropertyOptional({ enum: ['USER', 'HOST'] }) intended_role?: string;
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
  @ApiProperty() legal_acceptance_required!: boolean;
  @ApiProperty() strike_pending!: boolean;
  @ApiProperty({ type: 'object', nullable: true, additionalProperties: true })
  restriction!: Record<string, unknown> | null;
  @ApiProperty({ type: 'object', nullable: true, additionalProperties: true })
  deletion!: Record<string, unknown> | null;
}
export class SessionUserResponse {
  @ApiProperty({ format: 'uuid' }) id!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
}
export class SessionResponse {
  @ApiProperty({ type: SessionUserResponse }) user!: SessionUserResponse;
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
