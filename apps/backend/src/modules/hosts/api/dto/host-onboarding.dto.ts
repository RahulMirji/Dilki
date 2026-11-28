import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsString,
  Matches,
  MaxLength,
  ValidateIf,
  ValidateNested,
} from 'class-validator';
import { Type } from 'class-transformer';
import { SessionStateResponse } from '../../../auth/api/dto/session.response.js';
export class SetHostLanguagesRequest {
  @ApiProperty({ type: [String], minItems: 1, maxItems: 8, uniqueItems: true })
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(8)
  @ArrayUnique()
  @IsString({ each: true })
  languages!: string[];
}
export class HostLanguageResponse {
  @ApiProperty() code!: string;
  @ApiProperty() name!: string;
}
export class HostLanguagesResponse {
  @ApiProperty({ type: [HostLanguageResponse] }) options!: HostLanguageResponse[];
  @ApiProperty({ type: 'integer' }) max_selected!: number;
  @ApiProperty({ type: [String] }) selected!: string[];
}
export class AcceptHostTermsRequest {
  @ApiProperty({ type: String, maxLength: 64 })
  @IsString()
  @MaxLength(64)
  @Matches(/^[A-Za-z0-9][A-Za-z0-9._-]*$/)
  version!: string;
}
export class HostSessionResponse {
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
export class HostTutorialSectionResponse {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: ['HOST_GUIDELINES', 'PAYOUT', 'CONDUCT', 'CALL_HANDLING'] }) topic!: string;
  @ApiProperty() title!: string;
  @ApiProperty() body!: string;
}
export class HostTutorialTermsResponse {
  @ApiProperty({ enum: ['host_terms'] }) type!: string;
  @ApiProperty() version!: string;
  @ApiProperty() updated!: boolean;
}
export class HostTutorialResponse {
  @ApiProperty({ type: [HostTutorialSectionResponse] }) sections!: HostTutorialSectionResponse[];
  @ApiProperty({ type: HostTutorialTermsResponse }) terms!: HostTutorialTermsResponse;
  @ApiProperty({ type: 'object', nullable: true, additionalProperties: true }) video!: null;
}
export class HostChannelsRequest {
  @ApiPropertyOptional() @ValidateIf((_, v) => v !== undefined) @IsBoolean() voice?: boolean;
  @ApiPropertyOptional() @ValidateIf((_, v) => v !== undefined) @IsBoolean() video?: boolean;
  @ApiPropertyOptional() @ValidateIf((_, v) => v !== undefined) @IsBoolean() chat?: boolean;
}
export class SetHostAvailabilityRequest {
  @ApiPropertyOptional() @ValidateIf((_, v) => v !== undefined) @IsBoolean() online?: boolean;
  @ApiPropertyOptional({ type: HostChannelsRequest })
  @ValidateIf((_, v) => v !== undefined)
  @ValidateNested()
  @Type(() => HostChannelsRequest)
  channels?: HostChannelsRequest;
}
export class HostChannelsResponse {
  @ApiProperty() voice!: boolean;
  @ApiProperty() video!: boolean;
  @ApiProperty() chat!: boolean;
}
export class HostRequirementsResponse {
  @ApiProperty({ type: [String] }) languages!: string[];
  @ApiProperty() terms_accepted!: boolean;
}
export class HostAvailabilityResponse {
  @ApiProperty() online!: boolean;
  @ApiProperty() on_call!: boolean;
  @ApiProperty({ type: HostChannelsResponse }) channels!: HostChannelsResponse;
  @ApiProperty({ type: HostRequirementsResponse }) requirements!: HostRequirementsResponse;
  @ApiProperty({ type: 'object', nullable: true, additionalProperties: true }) auto_offline!: null;
}
export class HostTodayStatsResponse {
  @ApiProperty({ type: 'integer' }) diamonds!: number;
  @ApiProperty({ type: 'integer' }) calls_completed!: number;
  @ApiProperty({ type: 'integer' }) talk_seconds!: number;
  @ApiProperty({ type: 'integer' }) missed_calls!: number;
}
export class HostStatsResponse {
  @ApiProperty({ type: HostTodayStatsResponse }) today!: HostTodayStatsResponse;
}
