import {
  ApiExtraModels,
  ApiProperty,
  ApiPropertyOptional,
  getSchemaPath,
} from '@nestjs/swagger';

export class WalletOfferMoneyResponse {
  @ApiProperty() currency!: string;
  @ApiProperty({ type: 'integer', minimum: 0 }) amount_minor!: number;
}

@ApiExtraModels(WalletOfferMoneyResponse)
export class WalletOfferResponse {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: ['FIRST_RECHARGE', 'PROMO'] }) kind!: string;
  @ApiProperty() bundle_id!: string;
  @ApiProperty({ type: 'integer', minimum: 1 }) diamonds!: number;
  @ApiPropertyOptional({ type: 'integer', minimum: 0 })
  bonus_diamonds?: number;
  @ApiProperty({ type: WalletOfferMoneyResponse })
  price!: WalletOfferMoneyResponse;
  @ApiPropertyOptional({
    oneOf: [{ $ref: getSchemaPath(WalletOfferMoneyResponse) }, { type: 'null' }],
  })
  original_price?: WalletOfferMoneyResponse | null;
  @ApiPropertyOptional({ type: String, format: 'date-time', nullable: true })
  expires_at?: string | null;
}

@ApiExtraModels(WalletOfferResponse)
export class GetWalletOfferResponse {
  @ApiProperty({
    oneOf: [{ $ref: getSchemaPath(WalletOfferResponse) }, { type: 'null' }],
  })
  offer!: WalletOfferResponse | null;
}
