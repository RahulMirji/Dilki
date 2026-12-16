import { Type } from "class-transformer";
import { IsIn, IsInt, IsOptional, IsUUID, Max, Min } from "class-validator";
import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { rejectReasons } from "../../../domain/verification-policy.js";

export class AdminListVerificationsRequest {
  @ApiPropertyOptional({
    enum: ["PENDING", "APPROVED", "REJECTED"],
    default: "PENDING",
  })
  @IsIn(["PENDING", "APPROVED", "REJECTED"])
  status = "PENDING";
  @ApiPropertyOptional({ format: "uuid" })
  @IsOptional()
  @IsUUID()
  cursor?: string;
  @ApiPropertyOptional({ default: 25, minimum: 1, maximum: 25 })
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(25)
  limit = 25;
}
export class AdminDecideVerificationRequest {
  @ApiProperty({ enum: ["APPROVED", "REJECTED"] })
  @IsIn(["APPROVED", "REJECTED"])
  decision!: "APPROVED" | "REJECTED";
  @ApiPropertyOptional({ enum: rejectReasons })
  @IsOptional()
  @IsIn(rejectReasons)
  reason_code?: string;
}
export class AdminVerificationItem {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "uuid" }) user_id!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty() language!: string;
  @ApiProperty({ enum: ["PENDING", "APPROVED", "REJECTED"] }) status!: string;
  @ApiProperty({ format: "date-time" }) submitted_at!: string;
  @ApiProperty({ format: "date-time" }) sla_due_at!: string;
}
export class AdminVerificationListResponse {
  @ApiProperty({ type: [AdminVerificationItem] })
  items!: AdminVerificationItem[];
  @ApiProperty({ type: String, format: "uuid", nullable: true }) next_cursor!:
    | string
    | null;
}
export class AdminReviewActivity {
  @ApiProperty({ format: "date" }) day!: string;
  @ApiProperty({ minimum: 0 }) submitted!: number;
  @ApiProperty({ minimum: 0 }) reviewed!: number;
}
export class AdminRecentDecision {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty({ type: String, nullable: true }) nickname!: string | null;
  @ApiProperty({ enum: ["APPROVED", "REJECTED"] }) status!: string;
  @ApiProperty({ format: "date-time" }) decided_at!: string;
}
export class AdminDashboardResponse {
  @ApiProperty() pending!: number;
  @ApiProperty() overdue!: number;
  @ApiProperty() approved_today!: number;
  @ApiProperty() rejected_today!: number;
  @ApiProperty({ type: [AdminVerificationItem] })
  oldest_pending!: AdminVerificationItem[];
  @ApiProperty({ type: [AdminReviewActivity] })
  review_activity!: AdminReviewActivity[];
  @ApiProperty({ type: [AdminRecentDecision] })
  recent_decisions!: AdminRecentDecision[];
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminVerificationVideo {
  @ApiProperty({ enum: ["signed", "local", "expired", "missing"] })
  kind!: string;
  @ApiProperty({ type: String, nullable: true }) url!: string | null;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  expires_at!: string | null;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  deletion_due_at!: string | null;
}
export class AdminVerificationResponse extends AdminVerificationItem {
  @ApiProperty({ format: "date-time" }) server_time!: string;
  @ApiProperty({ type: [String] }) sentences!: string[];
  @ApiProperty() account_status!: string;
  @ApiProperty({ type: String, nullable: true }) reviewer_id!: string | null;
  @ApiProperty({ type: String, nullable: true }) reviewer_name!: string | null;
  @ApiProperty({ type: String, nullable: true }) reason_code!: string | null;
  @ApiProperty({ type: String, format: "date-time", nullable: true })
  decided_at!: string | null;
  @ApiProperty() permanent!: boolean;
  @ApiProperty({ type: AdminVerificationVideo }) video!: AdminVerificationVideo;
}
export class AdminVerificationDecisionResponse {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["APPROVED", "REJECTED"] }) status!: string;
}
