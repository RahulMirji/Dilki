import { ApiProperty } from "@nestjs/swagger";
import { IsEmail, IsString, Matches, MaxLength } from "class-validator";

export class AdminLoginRequest {
  @ApiProperty({ format: "email", maxLength: 254 })
  @IsEmail()
  @MaxLength(254)
  email!: string;
  @ApiProperty({ maxLength: 256 })
  @IsString()
  @MaxLength(256)
  password!: string;
}
export class AdminChallengeRequest {
  @ApiProperty({ pattern: "^[a-f0-9]{64}$" })
  @Matches(/^[a-f0-9]{64}$/)
  challenge_token!: string;
}
export class AdminVerifyRequest extends AdminChallengeRequest {
  @ApiProperty({ pattern: "^\\d{6}$" }) @Matches(/^\d{6}$/) code!: string;
}
export class AdminChallengeResponse {
  @ApiProperty() challenge_token!: string;
  @ApiProperty() email_hint!: string;
  @ApiProperty({ format: "date-time" }) resend_at!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
  @ApiProperty() expires_in!: number;
  @ApiProperty() resend_after!: number;
}
export class AdminSessionResponse {
  @ApiProperty() session_token!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
}
export class AdminCapabilitiesResponse {
  @ApiProperty() finance_read!: boolean;
  @ApiProperty() pricing_write!: boolean;
  @ApiProperty() kyc_review!: boolean;
  @ApiProperty() payout_review!: boolean;
  @ApiProperty() users_read!: boolean;
  @ApiProperty() users_manage!: boolean;
  @ApiProperty() users_delete!: boolean;
}
export class AdminProfileResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() email!: string;
  @ApiProperty() name!: string;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
  @ApiProperty({ type: AdminCapabilitiesResponse })
  capabilities!: AdminCapabilitiesResponse;
}
export class AdminLogoutResponse {
  @ApiProperty() ok!: boolean;
}
