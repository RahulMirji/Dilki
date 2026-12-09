import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  IsEmail,
  IsISO8601,
  IsOptional,
  IsString,
  Matches,
  MaxLength,
} from "class-validator";
export class ReceiptEmailChallengeRequest {
  @ApiProperty({ format: "email", maxLength: 254 })
  @IsEmail()
  @MaxLength(254)
  email!: string;
}
export class ReceiptEmailVerifyRequest {
  @ApiProperty({ pattern: "^\\d{6}$" })
  @IsString()
  @Matches(/^\d{6}$/)
  code!: string;
}
export class ReceiptExportRequest {
  @ApiProperty({ maxLength: 100 })
  @IsString()
  @Matches(/^[a-zA-Z0-9_-]{43}$/)
  destination_grant!: string;
  @ApiPropertyOptional({ format: "date-time" })
  @IsOptional()
  @IsISO8601({ strict: true })
  from?: string;
  @ApiPropertyOptional({ format: "date-time" })
  @IsOptional()
  @IsISO8601({ strict: true })
  to?: string;
}
export class ReceiptEmailChallengeResponse {
  @ApiProperty({ format: "uuid" }) challenge_id!: string;
  @ApiProperty() masked_destination!: string;
  @ApiProperty() resend_after_seconds!: number;
  @ApiProperty() expires_in_seconds!: number;
}
export class ReceiptEmailVerifyResponse {
  @ApiProperty() destination_grant!: string;
  @ApiProperty() expires_in_seconds!: number;
}
export class ReceiptExportStatusResponse {
  @ApiProperty({ format: "uuid" }) export_id!: string;
  @ApiProperty({
    enum: [
      "QUEUED",
      "PROCESSING",
      "ACCEPTED",
      "FAILED",
      "CANCELLED",
      "EMPTY",
      "REVIEW",
    ],
  })
  status!: string;
  @ApiProperty({ type: String, nullable: true }) masked_destination!:
    | string
    | null;
  @ApiProperty({ type: String, nullable: true }) failure_code!: string | null;
  @ApiProperty({
    description:
      "True only for explicit local/test capture. Provider acceptance does not prove inbox delivery.",
  })
  captured!: boolean;
}
