import {
  Body,
  Controller,
  Get,
  HttpCode,
  Inject,
  Post,
  Req,
  UseGuards,
} from "@nestjs/common";
import { ApiOperation, ApiProperty, ApiOkResponse } from "@nestjs/swagger";
import {
  ArrayMaxSize,
  ArrayMinSize,
  IsArray,
  IsInt,
  IsOptional,
  IsString,
  IsUUID,
  Max,
  MaxLength,
  Min,
  ValidateNested,
} from "class-validator";
import { Type } from "class-transformer";
import { randomUUID } from "node:crypto";
import {
  AdminArea,
  AdminSessionGuard,
  type AdminRequest,
} from "../../../admin-access/api/admin-session.guard.js";
import { AdminDatabase } from "../../../admin-access/infrastructure/admin-database.js";
import { ApiError } from "../../../../platform/http/api-exception.filter.js";
import { MAX_PACKAGE_SUBUNITS, hasValidPackageValue } from "../../domain/mvp-pricing.js";
class PackagePrice {
  @ApiProperty() @IsString() @MaxLength(40) code!: string;
  @ApiProperty() @IsString() @MaxLength(80) name!: string;
  @ApiProperty() @IsInt() @Min(100) @Max(5000000) amount_paise!: number;
  @ApiProperty() @IsInt() @Min(1) @Max(MAX_PACKAGE_SUBUNITS) credited_subunits!: number;
}
export class PublishPricing {
  @ApiProperty({required:false}) @IsOptional() @IsInt() @Min(1) @Max(100) messages_per_block?: number;
  @ApiProperty({ format: "uuid" }) @IsUUID() previous_version!: string;
  @ApiProperty() @IsString() @MaxLength(300) reason!: string;
  @ApiProperty()
  @IsInt()
  @Min(60)
  @Max(600000)
  voice_subunits_per_minute!: number;
  @ApiProperty()
  @IsInt()
  @Min(60)
  @Max(600000)
  video_subunits_per_minute!: number;
  @ApiProperty()
  @IsInt()
  @Min(0)
  @Max(600000)
  voice_host_paise_per_minute!: number;
  @ApiProperty()
  @IsInt()
  @Min(0)
  @Max(600000)
  video_host_paise_per_minute!: number;
  @ApiProperty() @IsInt() @Min(1) @Max(10000) message_subunits!: number;
  @ApiProperty() @IsInt() @Min(0) @Max(10000) message_host_paise!: number;
  @ApiProperty() @IsInt() @Min(0) @Max(1000) free_messages!: number;
  @ApiProperty({ type: [PackagePrice] })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(30)
  @ValidateNested({ each: true })
  @Type(() => PackagePrice)
  bundles!: PackagePrice[];
}
@AdminArea()
@UseGuards(AdminSessionGuard)
@Controller("admin/v1/commerce")
export class CommerceController {
  constructor(@Inject(AdminDatabase) private readonly db: AdminDatabase) {}
  private access(req: AdminRequest, write = false) {
    if (!req.admin.finance_read || (write && !req.admin.pricing_write))
      throw new ApiError("ADMIN_COMMERCE_FORBIDDEN", 403);
  }
  @Get()
  @ApiOperation({ operationId: "adminGetCommerce" })
  @ApiOkResponse({schema:{type:'object',required:['pricing','bundles','orders','can_publish'],properties:{pricing:{type:'object',additionalProperties:true},bundles:{type:'array',items:{type:'object',additionalProperties:true}},orders:{type:'array',items:{type:'object',additionalProperties:true}},can_publish:{type:'boolean'}}}})
  async get(@Req() req: AdminRequest) {
    this.access(req);
    const p = (
      await this.db.pool.query(
        "SELECT * FROM wallet_pricing_versions WHERE active",
      )
    ).rows[0];
    const bundles = (
      await this.db.pool.query(
        "SELECT * FROM wallet_bundles WHERE pricing_version_id=$1 ORDER BY sort_order",
        [p.id],
      )
    ).rows;
    const orders = (
      await this.db.pool.query(
        "SELECT id,user_id,bundle_name,amount_paise,state,review_reason,provider_order_id,provider_payment_id,created_at FROM wallet_purchase_orders ORDER BY created_at DESC LIMIT 50",
      )
    ).rows;
    return {
      pricing: p,
      bundles,
      orders,
      can_publish: req.admin.pricing_write,
      max_package_subunits: MAX_PACKAGE_SUBUNITS,
    };
  }
  @Post("publish")
  @HttpCode(200)
  @ApiOperation({ operationId: "adminPublishPricing" })
  @ApiOkResponse({schema:{type:'object',required:['pricing_version'],properties:{pricing_version:{type:'string',format:'uuid'}}}})
  async publish(@Req() req: AdminRequest, @Body() body: PublishPricing) {
    this.access(req, true);
    if (
      !body.reason.trim() ||
      new Set(body.bundles.map((b) => b.code)).size !== body.bundles.length ||
      body.bundles.some((b) => !b.name.trim() || !/^[a-z0-9_-]+$/.test(b.code))
    )
      throw new ApiError("VALIDATION_FAILED");
    const client = await this.db.pool.connect();
    try {
      await client.query("BEGIN");
      await client.query(
        "SELECT 1 FROM pg_advisory_xact_lock(hashtextextended('wallet:pricing-publication',0))",
      );
      const p = (
        await client.query(
          "SELECT * FROM wallet_pricing_versions WHERE active FOR UPDATE",
        )
      ).rows[0];
      if (p.id !== body.previous_version)
        throw new ApiError("WALLET_PRICING_CHANGED", 409);
      const denomination = Number(p.subunits_per_diamond);
      if(p.billing_policy==="LEGACY_SECONDS"&&(body.messages_per_block??1)!==1)
        throw new ApiError("WALLET_LEGACY_MESSAGES_REQUIRE_SINGLE_UNIT",422);
      if(p.billing_policy==="WHOLE_DIAMOND_SECONDS"&&
        (!hasValidPackageValue(body.bundles,denomination)||body.message_subunits%denomination!==0))
        throw new ApiError("WALLET_INVALID_PACKAGE_VALUE",422);
      if (
        [
          body.voice_subunits_per_minute,
          body.video_subunits_per_minute,
        ].some((x) => x % 60 !== 0) ||
        body.voice_subunits_per_minute % denomination !== 0 ||
        body.video_subunits_per_minute % denomination !== 0
      )
        throw new ApiError(
          "PRICING_REQUIRES_EXACT_SECOND_AND_DISPLAY_UNITS",
          422,
        );
      const id = randomUUID();
      const nextVersion=Number((await client.query("SELECT COALESCE(max(version),0)+1 AS version FROM wallet_pricing_versions")).rows[0].version);
      await client.query(
        "UPDATE wallet_pricing_versions SET active=false WHERE id=$1",
        [p.id],
      );
      await client.query(
        `INSERT INTO wallet_pricing_versions(id,version,subunits_per_diamond,voice_subunits_per_minute,video_subunits_per_minute,voice_host_paise_per_minute,video_host_paise_per_minute,message_subunits,message_host_paise,free_messages,introductions,active,billing_policy,messages_per_block)
    VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,true,$12,$13)`,
        [
          id,
          nextVersion,
          denomination,
          body.voice_subunits_per_minute,
          body.video_subunits_per_minute,
          body.voice_host_paise_per_minute,
          body.video_host_paise_per_minute,
          body.message_subunits,
          body.message_host_paise,
          body.free_messages,
          p.introductions,
          p.billing_policy,
          body.messages_per_block??p.messages_per_block,
        ],
      );
      for (const [i, b] of body.bundles.entries())
        await client.query(
          "INSERT INTO wallet_bundles(pricing_version_id,code,name,amount_paise,credited_subunits,sort_order) VALUES($1,$2,$3,$4,$5,$6)",
          [id, b.code, b.name, b.amount_paise, b.credited_subunits, i],
        );
      await client.query(
        "INSERT INTO commercial_audit_events(actor_id,action,target_id,reason,payload) VALUES($1,$2,$3,$4,$5)",
        [
          req.admin.id,
          "PRICING_PUBLISHED",
          id,
          body.reason,
          JSON.stringify({ previous_version: p.id }),
        ],
      );
      await client.query("COMMIT");
      return { pricing_version: id };
    } catch (error) {
      await client.query("ROLLBACK");
      throw error;
    } finally {
      client.release();
    }
  }
}
