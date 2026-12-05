import {
  Body,
  Controller,
  Get,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UseGuards,
} from "@nestjs/common";
import {
  ApiOperation,
  ApiOkResponse,
  ApiProperty,
  ApiPropertyOptional,
} from "@nestjs/swagger";
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsInt,
  IsISO8601,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
} from "class-validator";
import { randomUUID } from "node:crypto";
import {
  AdminArea,
  AdminSessionGuard,
  type AdminRequest,
} from "../../../admin-access/api/admin-session.guard.js";
import { AdminDatabase } from "../../../admin-access/infrastructure/admin-database.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";
export class PublishPromotion {
  @ApiProperty({ format: "uuid" }) @IsUUID() previous_version!: string;
  @ApiProperty() @IsString() @MaxLength(300) reason!: string;
  @ApiProperty() @IsInt() @Min(1) @Max(99) percent!: number;
  @ApiProperty({ type: [Number] })
  @IsArray()
  @ArrayMaxSize(8)
  @ArrayUnique()
  @IsInt({ each: true })
  @Min(1, { each: true })
  @Max(99, { each: true })
  segments!: number[];
  @ApiProperty() @IsInt() @Min(100) @Max(5000000) min_paise!: number;
  @ApiProperty() @IsInt() @Min(1) @Max(500000) max_discount_paise!: number;
  @ApiProperty() @IsInt() @Min(1) @Max(50000000) daily_budget_paise!: number;
  @ApiProperty() @IsInt() @Min(1) @Max(168) ttl_hours!: number;
  @ApiProperty({ type: [String] })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(30)
  @ArrayUnique()
  @IsString({ each: true })
  bundle_codes!: string[];
  @ApiPropertyOptional({ type: String, nullable: true, format: "date-time" })
  @IsOptional()
  @IsString()
  @IsISO8601({ strict: true })
  ends_at?: string | null;
}
export class PausePromotion {
  @ApiProperty() @IsBoolean() paused!: boolean;
  @ApiProperty() @IsString() @MaxLength(300) reason!: string;
}
@AdminArea()
@UseGuards(AdminSessionGuard)
@Controller("admin/v1/commerce/promotions")
export class PromotionsAdminController {
  constructor(@Inject(AdminDatabase) private readonly db: AdminDatabase) {}
  private access(req: AdminRequest, write = false) {
    if (!req.admin.finance_read || (write && !req.admin.pricing_write))
      throw new ApiError("ADMIN_COMMERCE_FORBIDDEN", 403);
  }
  @Get()
  @ApiOperation({ operationId: "adminGetPromotions" })
  @ApiOkResponse({schema:{type:'object',required:['campaigns','grants','can_publish'],properties:{campaigns:{type:'array',items:{type:'object',additionalProperties:true}},grants:{type:'array',items:{type:'object',additionalProperties:true}},can_publish:{type:'boolean'}}}})
  async list(@Req() req: AdminRequest) {
    this.access(req);
    return {
      campaigns: (
        await this.db.pool.query(
          "SELECT * FROM wallet_promotion_campaigns WHERE active ORDER BY kind",
        )
      ).rows,
      grants: (
        await this.db.pool.query(
          "SELECT g.id,g.user_id,c.kind,g.percent,g.expires_at,g.bound_order_id,g.redeemed_at,g.used_discount_paise FROM wallet_promotion_grants g JOIN wallet_promotion_campaigns c ON c.id=g.campaign_id ORDER BY g.created_at DESC LIMIT 50",
        )
      ).rows,
      can_publish: req.admin.pricing_write,
    };
  }
  @Post("publish")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminPublishPromotion" })
  @ApiOkResponse({schema:{type:'object',required:['campaign_version'],properties:{campaign_version:{type:'string',format:'uuid'}}}})
  async publish(@Req() req: AdminRequest, @Body() body: PublishPromotion) {
    this.access(req, true);
    if (
      !body.reason.trim() ||
      body.daily_budget_paise < body.max_discount_paise ||
      body.bundle_codes.some((c) => !/^[a-z0-9_-]{1,40}$/.test(c)) ||
      (body.ends_at != null &&
        (!/(Z|[+-]\d{2}:\d{2})$/i.test(body.ends_at) || !Number.isFinite(Date.parse(body.ends_at)) ||
          Date.parse(body.ends_at) <= Date.now()))
    )
      throw new ApiError("VALIDATION_FAILED");
    const tx = await this.db.pool.connect();
    try {
      await tx.query("BEGIN");
      await tx.query(
        "SELECT 1 FROM pg_advisory_xact_lock(hashtextextended('wallet:promotion-publication',0))",
      );
      const c = (
        await tx.query(
          "SELECT * FROM wallet_promotion_campaigns WHERE id=$1 AND active FOR UPDATE",
          [body.previous_version],
        )
      ).rows[0];
      if (!c) throw new ApiError("PROMOTION_CHANGED", 409);
      if (c.kind === "SPIN" && body.segments.length < 2)
        throw new ApiError("VALIDATION_FAILED");
      const known = (
        await tx.query(
          "SELECT code FROM wallet_bundles b JOIN wallet_pricing_versions p ON p.id=b.pricing_version_id WHERE b.active AND p.active",
        )
      ).rows;
      if (body.bundle_codes.some((code) => !known.some((b) => b.code === code)))
        throw new ApiError("WALLET_BUNDLE_CHANGED", 409);
      await tx.query(
        "UPDATE wallet_promotion_campaigns SET active=false WHERE id=$1",
        [c.id],
      );
      const id = randomUUID();
      await tx.query(
        "INSERT INTO wallet_promotion_campaigns(id,campaign_key,version,kind,percent,segments,min_paise,max_discount_paise,daily_budget_paise,ttl_hours,bundle_codes,ends_at,paused) VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13)",
        [
          id,
          c.campaign_key,
          c.version + 1,
          c.kind,
          body.percent,
          JSON.stringify(body.segments),
          body.min_paise,
          body.max_discount_paise,
          body.daily_budget_paise,
          body.ttl_hours,
          body.bundle_codes,
          body.ends_at ?? null,
          c.paused,
        ],
      );
      await tx.query(
        "INSERT INTO commercial_audit_events(actor_id,action,target_id,reason,payload) VALUES($1,$2,$3,$4,$5)",
        [
          req.admin.id,
          "PROMOTION_PUBLISHED",
          id,
          body.reason,
          JSON.stringify({ ...body, previous_version: c.id }),
        ],
      );
      await tx.query("COMMIT");
      return { campaign_version: id };
    } catch (e) {
      await tx.query("ROLLBACK");
      throw e;
    } finally {
      tx.release();
    }
  }
  @Post(":id/pause")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminPausePromotion" })
  @ApiOkResponse({schema:{type:'object',required:['paused'],properties:{paused:{type:'boolean'}}}})
  async pause(
    @Req() req: AdminRequest,
    @Param("id", new ParseUUIDPipe()) id: string,
    @Body() body: PausePromotion,
  ) {
    this.access(req, true);
    if (!body.reason.trim()) throw new ApiError("VALIDATION_FAILED");
    const tx = await this.db.pool.connect();
    try {
      await tx.query("BEGIN");
      await tx.query(
        "SELECT 1 FROM pg_advisory_xact_lock(hashtextextended('wallet:promotion-publication',0))",
      );
      const c = (
        await tx.query(
          "SELECT campaign_key FROM wallet_promotion_campaigns WHERE id=$1",
          [id],
        )
      ).rows[0];
      if (!c) throw new ApiError("PROMOTION_NOT_FOUND", 404);
      await tx.query(
        "UPDATE wallet_promotion_campaigns SET paused=$1 WHERE campaign_key=$2",
        [body.paused, c.campaign_key],
      );
      await tx.query(
        "INSERT INTO commercial_audit_events(actor_id,action,target_id,reason,payload) VALUES($1,$2,$3,$4,$5)",
        [
          req.admin.id,
          "PROMOTION_PAUSED",
          id,
          body.reason,
          JSON.stringify({ paused: body.paused }),
        ],
      );
      await tx.query("COMMIT");
      return { paused: body.paused };
    } catch (e) {
      await tx.query("ROLLBACK");
      throw e;
    } finally {
      tx.release();
    }
  }
}
