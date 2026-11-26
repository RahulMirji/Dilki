import { ApiProperty } from '@nestjs/swagger';

export class ProfileChoiceResponse {
  @ApiProperty() code!: string;
  @ApiProperty() name!: string;
}
export class ProfileNicknameRulesResponse {
  @ApiProperty({ type: 'integer', minimum: 1 }) max_length!: number;
}
export class ProfileDateOfBirthRulesResponse {
  @ApiProperty({ type: 'integer', minimum: 18 }) min_age!: number;
  @ApiProperty({ type: 'integer', minimum: 18 }) max_age!: number;
}
export class ProfileLanguageRulesResponse {
  @ApiProperty({ type: 'integer', minimum: 1 }) min!: number;
  @ApiProperty({ type: 'integer', minimum: 1 }) max!: number;
  @ApiProperty({ type: [ProfileChoiceResponse], minItems: 1 })
  options!: ProfileChoiceResponse[];
}
export class ProfileAvatarPresetResponse {
  @ApiProperty() id!: string;
  @ApiProperty({ enum: ['MALE', 'FEMALE'] }) gender!: string;
  @ApiProperty() url!: string;
}
export class ProfileAvatarRulesResponse {
  @ApiProperty({ oneOf: [{ type: 'string', enum: ['MALE', 'FEMALE'] }, { type: 'null' }] })
  gender!: 'MALE' | 'FEMALE' | null;
  @ApiProperty({ type: 'integer', maximum: 512 }) max_dimension!: number;
  @ApiProperty({ type: 'integer', maximum: 100000 }) max_bytes!: number;
  @ApiProperty({ type: 'integer', maximum: 5000000 }) max_input_bytes!: number;
  @ApiProperty({
    type: [ProfileAvatarPresetResponse],
    minItems: 0,
    maxItems: 10,
  })
  presets!: ProfileAvatarPresetResponse[];
}
export class GetProfileOptionsResponse {
  @ApiProperty({ type: ProfileAvatarRulesResponse })
  avatar!: ProfileAvatarRulesResponse;
  @ApiProperty({ type: ProfileNicknameRulesResponse })
  nickname!: ProfileNicknameRulesResponse;
  @ApiProperty({ type: ProfileDateOfBirthRulesResponse })
  date_of_birth!: ProfileDateOfBirthRulesResponse;
  @ApiProperty({ type: ProfileLanguageRulesResponse })
  languages!: ProfileLanguageRulesResponse;
  @ApiProperty({ type: [ProfileChoiceResponse], minItems: 1 })
  states!: ProfileChoiceResponse[];
}
