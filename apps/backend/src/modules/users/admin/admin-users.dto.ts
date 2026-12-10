import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { Type } from "class-transformer";
import {
  IsDateString,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Matches,
  Max,
  MaxLength,
  Min,
  MinLength,
} from "class-validator";

export const userStatuses = [
  "ACTIVE",
  "SUSPENDED",
  "BANNED",
  "UNDERAGE_BLOCKED",
  "DELETING",
  "DELETED",
] as const;
export const userActions = [
  "SUSPEND",
  "RESUME",
  "BAN",
  "UNBAN",
  "FORCE_LOGOUT",
  "SCHEDULE_DELETION",
  "CANCEL_DELETION",
] as const;
export const restrictionReasons = [
  "INAPPROPRIATE_CONTENT",
  "HARASSMENT",
  "FRAUD",
  "IMPERSONATION",
] as const;

export class AdminUserPageQuery {
  @ApiPropertyOptional({ minimum: 1, maximum: 50, default: 25 })
  @IsOptional()
  @Type(() => Number)
  @IsInt()
  @Min(1)
  @Max(50)
  limit?: number;
  @ApiPropertyOptional({ maxLength: 1500 })
  @IsOptional()
  @IsString()
  @MaxLength(1500)
  cursor?: string;
}
export class AdminUsersQuery extends AdminUserPageQuery {
  @ApiPropertyOptional({
    maxLength: 80,
    description: "Public ID, UUID or nickname; phone lookup uses POST.",
  })
  @IsOptional()
  @IsString()
  @MaxLength(80)
  query?: string;
  @ApiPropertyOptional({ enum: ["USER", "HOST"] })
  @IsOptional()
  @IsIn(["USER", "HOST"])
  role?: string;
  @ApiPropertyOptional({ enum: userStatuses })
  @IsOptional()
  @IsIn(userStatuses)
  status?: string;
  @ApiPropertyOptional({ format: "date-time" })
  @IsOptional()
  @IsDateString({ strict: true })
  @Matches(/T.*(?:Z|[+-]\d{2}:\d{2})$/)
  from?: string;
  @ApiPropertyOptional({ format: "date-time" })
  @IsOptional()
  @IsDateString({ strict: true })
  @Matches(/T.*(?:Z|[+-]\d{2}:\d{2})$/)
  to?: string;
}
export class AdminPhoneLookup {
  @ApiProperty({ pattern: "^\\+91[6-9][0-9]{9}$" })
  @IsString()
  @Matches(/^\+91[6-9][0-9]{9}$/)
  phone!: string;
}
export class AdminUserCommand {
  @ApiProperty({ format: "uuid" }) @IsUUID() request_key!: string;
  @ApiProperty({ pattern: "^(0|[1-9][0-9]{0,18})$" })
  @IsString()
  @Matches(/^(0|[1-9][0-9]{0,18})$/)
  expected_revision!: string;
  @ApiProperty({ minLength: 1, maxLength: 500 })
  @IsString()
  @MinLength(1)
  @MaxLength(500)
  private_note!: string;
}
export class AdminUserAction extends AdminUserCommand {
  @ApiProperty({ enum: userActions })
  @IsIn(userActions)
  action!: (typeof userActions)[number];
  @ApiPropertyOptional({ enum: restrictionReasons })
  @IsOptional()
  @IsIn(restrictionReasons)
  reason_code?: string;
  @ApiPropertyOptional({ format: "date-time" })
  @IsOptional()
  @IsDateString({ strict: true })
  @Matches(/T.*(?:Z|[+-]\d{2}:\d{2})$/)
  suspended_until?: string;
  @ApiPropertyOptional({ maxLength: 20 })
  @IsOptional()
  @IsString()
  @MaxLength(20)
  confirmation?: string;
}
export class AdminIssueWarning extends AdminUserCommand {
  @ApiProperty({ format: "uuid" }) @IsUUID() call_id!: string;
  @ApiProperty({ enum: restrictionReasons })
  @IsIn(restrictionReasons)
  violation!: string;
  @ApiProperty({ format: "date-time" })
  @IsDateString({ strict: true })
  @Matches(/T.*(?:Z|[+-]\d{2}:\d{2})$/)
  expires_at!: string;
}
export class AdminUserSummary {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty({ nullable: true, type: String }) nickname!: string | null;
  @ApiProperty({ enum: ["USER", "HOST"] }) role!: string;
  @ApiProperty({ enum: userStatuses }) status!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ nullable: true, type: String }) phone_masked!: string | null;
  @ApiProperty({ nullable: true, type: String }) verification_status!:
    | string
    | null;
  @ApiProperty({ pattern: "^[0-9]+$" }) admin_revision!: string;
}
export class AdminUsersPage {
  @ApiProperty({ type: [AdminUserSummary] }) items!: AdminUserSummary[];
  @ApiProperty({ nullable: true, type: String }) next_cursor!: string | null;
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminUserRestriction {
  @ApiProperty({ nullable: true, type: String }) reason!: string | null;
  @ApiProperty({ nullable: true, type: String }) reference_id!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  restricted_at!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  suspended_until!: string | null;
}
export class AdminUserIdentity extends AdminUserSummary {
  @ApiProperty() onboarding_step!: string;
  @ApiProperty({ type: AdminUserRestriction, nullable: true })
  restriction!: AdminUserRestriction | null;
}
export class AdminUserDeletion {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ enum: ["USER", "ADMIN"] }) origin!: string;
  @ApiProperty({ format: "date-time" }) delete_at!: string;
  @ApiProperty({ nullable: true, type: String }) blocked_reason!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  completed_at!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  restored_at!: string | null;
  @ApiProperty() can_cancel!: boolean;
}
export class AdminUserDetail {
  @ApiProperty({ type: AdminUserIdentity }) user!: AdminUserIdentity;
  @ApiProperty({ type: AdminUserDeletion, nullable: true })
  deletion!: AdminUserDeletion | null;
  @ApiProperty() active_calls!: number;
  @ApiProperty() active_sessions!: number;
  @ApiProperty({ type: [String], enum: userActions })
  allowed_actions!: string[];
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminUserReceipt {
  @ApiProperty({ format: "uuid" }) operation_id!: string;
  @ApiProperty({ format: "uuid" }) request_key!: string;
  @ApiProperty({ format: "uuid" }) account_id!: string;
  @ApiProperty() action!: string;
  @ApiProperty({ enum: userStatuses }) status!: string;
  @ApiProperty({ pattern: "^[0-9]+$" }) revision!: string;
  @ApiProperty({ format: "date-time" }) completed_at!: string;
  @ApiProperty() revoked_sessions!: number;
  @ApiProperty() call_termination_pending!: boolean;
  @ApiPropertyOptional({ format: "uuid" }) warning_id?: string;
}
export class AdminUserCall {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ enum: ["voice", "video"] }) kind!: string;
  @ApiProperty() status!: string;
  @ApiProperty({ format: "uuid" }) peer_id!: string;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  connected_at!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  ended_at!: string | null;
  @ApiProperty({ nullable: true, type: String }) end_reason!: string | null;
  @ApiProperty() billing_mode!: string;
}
export class AdminUserWarning {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ format: "uuid" }) call_id!: string;
  @ApiProperty({ enum: restrictionReasons }) violation!: string;
  @ApiProperty({ enum: ["WARNING"] }) level!: string;
  @ApiProperty({ enum: ["NONE"] }) consequence!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  acknowledged_at!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  reversed_at!: string | null;
}
export class AdminUserSession {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty({ format: "date-time" }) expires_at!: string;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  revoked_at!: string | null;
  @ApiProperty({ nullable: true, type: String }) platform!: string | null;
  @ApiProperty({ nullable: true, type: String }) app_version!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "date-time" })
  last_seen_at!: string | null;
}
export class AdminUserEvent {
  @ApiProperty({ format: "uuid" }) id!: string;
  @ApiProperty({ format: "date-time" }) created_at!: string;
  @ApiProperty() action!: string;
  @ApiProperty({ nullable: true, type: String }) actor_name!: string | null;
  @ApiProperty({ nullable: true, type: String, format: "uuid" }) operation_id!:
    | string
    | null;
  @ApiProperty({ nullable: true, type: String }) reason_code!: string | null;
  @ApiProperty({ nullable: true, type: String }) private_note!: string | null;
  @ApiProperty({ nullable: true, type: String }) before_status!: string | null;
  @ApiProperty({ nullable: true, type: String }) after_status!: string | null;
}
export class AdminUserCallsPage {
  @ApiProperty({ type: [AdminUserCall] }) items!: AdminUserCall[];
  @ApiProperty({ nullable: true, type: String }) next_cursor!: string | null;
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminUserWarningsPage {
  @ApiProperty({ type: [AdminUserWarning] }) items!: AdminUserWarning[];
  @ApiProperty({ nullable: true, type: String }) next_cursor!: string | null;
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminUserSessionsPage {
  @ApiProperty({ type: [AdminUserSession] }) items!: AdminUserSession[];
  @ApiProperty({ nullable: true, type: String }) next_cursor!: string | null;
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminUserEventsPage {
  @ApiProperty({ type: [AdminUserEvent] }) items!: AdminUserEvent[];
  @ApiProperty({ nullable: true, type: String }) next_cursor!: string | null;
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
export class AdminUserLedgerSummary {
  @ApiProperty({ enum: ["TEST"] }) realm!: string;
  @ApiProperty() kind!: string;
  @ApiProperty() unit!: string;
  @ApiProperty({ pattern: "^-?[0-9]+$" }) balance!: string;
  @ApiProperty({ pattern: "^[0-9]+$" }) reserved!: string;
  @ApiProperty() frozen!: boolean;
}
export class AdminUserFinancialSummary {
  @ApiProperty({ type: [AdminUserLedgerSummary] })
  accounts!: AdminUserLedgerSummary[];
  @ApiProperty() pending_withdrawals!: number;
  @ApiProperty({ format: "date-time" }) server_time!: string;
}
