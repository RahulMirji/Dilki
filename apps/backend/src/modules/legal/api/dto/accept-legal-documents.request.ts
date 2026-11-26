import { ApiProperty } from '@nestjs/swagger';
import { IsIn, IsString, Matches, MaxLength } from 'class-validator';
import { legalTypes, type LegalType } from '../../application/ports.js';

export class AcceptLegalDocumentsRequest {
  @ApiProperty({ enum: [...legalTypes] })
  @IsIn(legalTypes)
  type!: LegalType;

  @ApiProperty({
    minLength: 1,
    maxLength: 64,
    pattern: '^[A-Za-z0-9][A-Za-z0-9._-]*$',
    example: '3.2',
  })
  @IsString()
  @MaxLength(64)
  @Matches(/^[A-Za-z0-9][A-Za-z0-9._-]*$/)
  version!: string;
}
