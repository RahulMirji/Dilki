import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsIn, ValidateIf } from 'class-validator';
import { legalLanguages } from '../../application/ports.js';

export class GetLegalDocumentRequest {
  @ApiPropertyOptional({
    enum: [...legalLanguages],
    description: 'Requested document language. Falls back to English when unavailable.',
  })
  @ValidateIf((_, value) => value !== undefined)
  @IsIn(legalLanguages)
  lang?: string;
}
