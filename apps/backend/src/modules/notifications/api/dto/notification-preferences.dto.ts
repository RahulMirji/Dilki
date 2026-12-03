import { ApiExtraModels, ApiProperty, ApiPropertyOptional, getSchemaPath } from '@nestjs/swagger';
import { Type } from 'class-transformer';
import { IsObject, IsOptional, IsString, MaxLength, ValidateIf, ValidateNested } from 'class-validator';

export class QuietHoursBody {
  @ApiProperty({ example: '22:00', pattern: '^([01]\\d|2[0-3]):[0-5]\\d$' })
  @IsString()
  @MaxLength(5)
  from!: string;

  @ApiProperty({ example: '07:00', pattern: '^([01]\\d|2[0-3]):[0-5]\\d$', description: 'May be earlier than from: the window runs over midnight.' })
  @IsString()
  @MaxLength(5)
  to!: string;

  @ApiPropertyOptional({ enum: ['Asia/Kolkata'], description: 'Defaults to Asia/Kolkata, the only supported zone.' })
  @IsOptional()
  @IsString()
  @MaxLength(40)
  timezone?: string;
}

@ApiExtraModels(QuietHoursBody)
export class UpdateNotificationPreferencesRequest {
  @ApiPropertyOptional({
    type: 'object',
    additionalProperties: { type: 'boolean' },
    example: { offers: true },
    description: 'Only the categories sent change; others keep their saved value.',
  })
  @IsOptional()
  @IsObject()
  categories?: Record<string, unknown>;

  @ApiPropertyOptional({
    oneOf: [{ $ref: getSchemaPath(QuietHoursBody) }, { type: 'null' }],
    description: 'null turns quiet hours off.',
  })
  @ValidateIf((_, value) => value !== undefined && value !== null)
  @IsObject()
  @ValidateNested()
  @Type(() => QuietHoursBody)
  quiet_hours?: QuietHoursBody | null;
}

export class NotificationCategoryResponse {
  @ApiProperty() key!: string;
  @ApiProperty() enabled!: boolean;
  @ApiProperty({
    oneOf: [{ type: 'string', enum: ['ONLINE', 'SECURITY'] }, { type: 'null' }],
    description: 'null: the user may change it.',
  })
  lock!: string | null;
}

export class NotificationGroupResponse {
  @ApiProperty({ enum: ['FAVOURITE_HOSTS', 'HOST_ALERTS', 'OTHER'] }) kind!: string;
  @ApiProperty({ type: [NotificationCategoryResponse] }) categories!: NotificationCategoryResponse[];
}

export class QuietHoursResponse {
  @ApiProperty() from!: string;
  @ApiProperty() to!: string;
  @ApiProperty({ enum: ['Asia/Kolkata'] }) timezone!: string;
}

@ApiExtraModels(QuietHoursResponse)
export class NotificationPreferencesResponse {
  @ApiProperty({ type: [NotificationGroupResponse] }) groups!: NotificationGroupResponse[];
  @ApiProperty({
    oneOf: [{ type: 'string', enum: ['ALL', 'MAX_ONE_PER_DAY'] }, { type: 'null' }],
    description: 'Always null for now: presence alerts are not offered.',
  })
  presence_frequency!: string | null;
  @ApiProperty({
    oneOf: [{ $ref: getSchemaPath(QuietHoursResponse) }, { type: 'null' }],
    description: 'null: quiet hours are off.',
  })
  quiet_hours!: QuietHoursResponse | null;
}
