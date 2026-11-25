import { ApiProperty } from '@nestjs/swagger';
import { legalTypes, legalLanguages, type LegalBlock } from '../../application/ports.js';

export class GetLegalDocumentResponse {
  @ApiProperty({ enum: [...legalTypes] }) type!: string;
  @ApiProperty() version!: string;
  @ApiProperty({ enum: [...legalLanguages] }) locale!: string;
  @ApiProperty() title!: string;
  @ApiProperty({ format: 'date' }) effective_date!: string;
  @ApiProperty({ format: 'date-time' }) published_at!: string;
  @ApiProperty({
    type: 'array',
    minItems: 1,
    items: {
      oneOf: [
        {
          type: 'object',
          required: ['type', 'text'],
          additionalProperties: false,
          properties: {
            type: { type: 'string', enum: ['heading', 'paragraph'] },
            text: { type: 'string', minLength: 1 },
          },
        },
        {
          type: 'object',
          required: ['type', 'items'],
          additionalProperties: false,
          properties: {
            type: { type: 'string', enum: ['list'] },
            items: { type: 'array', minItems: 1, items: { type: 'string', minLength: 1 } },
          },
        },
      ],
    },
  })
  blocks!: LegalBlock[];
}
