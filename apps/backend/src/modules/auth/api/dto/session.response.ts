import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { hostStages } from "../../../verification/application/host-onboarding-state.js";
export class HostOnboardingResponse {
  @ApiProperty({ enum: [...hostStages] }) stage!: string;
  @ApiProperty({ type: String, nullable: true, format: "uuid" })
  application_id!: string | null;
  @ApiProperty({ enum: ["NONE", "PENDING", "APPROVED", "REJECTED"] })
  verification_status!: string;
  @ApiProperty() languages_confirmed!: boolean;
  @ApiProperty() terms_accepted!: boolean;
}
export class SessionStateResponse {
  @ApiProperty({ format: "uuid" }) account_id!: string;
  @ApiProperty({
    enum: ["ACTIVE", "SUSPENDED", "BANNED", "DELETING", "UNDERAGE_BLOCKED"],
  })
  status!: string;
  @ApiProperty({ enum: ["USER", "HOST"] }) role!: string;
  @ApiPropertyOptional({ enum: ["USER", "HOST"] }) intended_role?: string;
  @ApiPropertyOptional({ type: HostOnboardingResponse })
  host_onboarding?: HostOnboardingResponse;
  @ApiProperty({
    enum: [
      "GENDER",
      "ROLE",
      "PROFILE",
      "PERMISSIONS",
      "HOST_VERIFICATION",
      "DONE",
    ],
  })
  onboarding_step!: string;
  @ApiProperty() legal_acceptance_required!: boolean;
  @ApiProperty() strike_pending!: boolean;
  @ApiProperty({ type: "object", nullable: true, additionalProperties: true })
  restriction!: Record<string, unknown> | null;
  @ApiProperty({ type: "object", nullable: true, additionalProperties: true })
  deletion!: Record<string, unknown> | null;
}
export class SessionUserResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
}
export class SessionResponse {
  @ApiProperty({ type: SessionUserResponse }) user!: SessionUserResponse;
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
