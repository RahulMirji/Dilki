import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { Equals, IsIn, IsUUID } from 'class-validator';
import { SessionStateResponse } from '../../../auth/api/dto/session.response.js';
export class VerificationChallengeRequest {
  @ApiProperty({ enum: ['en', 'hi', 'kn', 'ta', 'te'] })
  @IsIn(['en', 'hi', 'kn', 'ta', 'te'])
  language!: string;
}
export class SubmitHostVerificationRequest {
  @ApiProperty({ format: 'uuid' }) @IsUUID() asset_id!: string;
  @ApiProperty({ format: 'uuid' }) @IsUUID() challenge_id!: string;
  @ApiProperty({ enum: ['VIDEO'] }) @Equals('VIDEO') method!: 'VIDEO';
}
export class ScriptLanguageResponse {
  @ApiProperty() code!: string;
  @ApiProperty() name!: string;
  @ApiProperty() native_name!: string;
}
export class ScriptLanguagesResponse {
  @ApiProperty({ type: [ScriptLanguageResponse] }) options!: ScriptLanguageResponse[];
  @ApiProperty() default!: string;
}
export class VerificationChallengeResponse {
  @ApiProperty({ format: 'uuid' }) challenge_id!: string;
  @ApiProperty() language!: string;
  @ApiProperty({ type: [String] }) sentences!: string[];
  @ApiProperty({ format: 'date-time' }) expires_at!: string;
  @ApiProperty({ type: 'integer' }) duration_seconds!: number;
  @ApiProperty({ type: 'integer' }) attempts_left!: number;
}
export class SubmitHostVerificationResponse {
  @ApiProperty({ format: 'uuid' }) id!: string;
  @ApiProperty({ enum: ['PENDING', 'APPROVED', 'REJECTED'] }) status!: string;
  @ApiProperty({ format: 'date-time' }) sla_due_at!: string;
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
export class HostVerificationStatusResponse {
  @ApiProperty({ type: String, nullable: true, format: 'uuid' }) id!: string | null;
  @ApiProperty({ enum: ['NONE', 'PENDING', 'APPROVED', 'REJECTED'] }) status!: string;
  @ApiProperty({ type: String, nullable: true, format: 'date-time' }) submitted_at!: string | null;
  @ApiProperty({ type: String, nullable: true, format: 'date-time' }) sla_due_at!: string | null;
  @ApiProperty() taking_longer!: boolean;
  @ApiProperty({ type: String, nullable: true }) reason!: string | null;
  @ApiProperty() permanent!: boolean;
  @ApiProperty() can_reapply!: boolean;
  @ApiProperty({ type: 'integer' }) attempts_left_today!: number;
  @ApiProperty({ type: 'integer', nullable: true }) retry_after!: number | null;
  @ApiProperty() tutorial_done!: boolean;
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
