import { ApiProperty, ApiPropertyOptional } from '@nestjs/swagger';
import { ArrayMaxSize, ArrayUnique, IsArray, IsIn, IsOptional,IsUUID } from 'class-validator';
import { profileLanguages } from '../../../users/domain/profile-options.catalogue.js';
import { GetVoiceCallResponse } from './voice-call.dto.js';

export class QuickMatchRequest {
  @ApiPropertyOptional({format:'uuid',deprecated:true,description:'Compatibility hint only. The server selects published pricing for new calls or paid chat blocks.'}) @IsOptional() @IsUUID() pricing_version?:string;
  @ApiProperty({ enum: ['voice', 'video'] }) @IsIn(['voice', 'video']) mode!: 'voice' | 'video';
  @ApiPropertyOptional({ type: [String], default: [], description: 'Prefer hosts speaking any supplied catalogue code; fall back to any eligible host.' })
  @IsOptional() @IsArray() @ArrayMaxSize(profileLanguages.length) @ArrayUnique()
  @IsIn(profileLanguages.map((language) => language.code), { each: true }) languages: string[] = [];
}
export class QuickMatchResponse extends GetVoiceCallResponse {
  @ApiProperty({ format: 'uuid' }) attempt_id!: string;
  @ApiProperty({ enum: ['PREFERRED', 'FALLBACK', 'ANY'] }) match_result!: string;
}
export class QuickMatchCancelledResponse {
  @ApiProperty() cancelled!: boolean;
}
