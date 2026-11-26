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
  @ApiProperty({ type: [ProfileChoiceResponse], minItems: 1 }) options!: ProfileChoiceResponse[];
}
export class GetProfileOptionsResponse {
  @ApiProperty({ type: ProfileNicknameRulesResponse }) nickname!: ProfileNicknameRulesResponse;
  @ApiProperty({ type: ProfileDateOfBirthRulesResponse })
  date_of_birth!: ProfileDateOfBirthRulesResponse;
  @ApiProperty({ type: ProfileLanguageRulesResponse }) languages!: ProfileLanguageRulesResponse;
  @ApiProperty({ type: [ProfileChoiceResponse], minItems: 1 }) states!: ProfileChoiceResponse[];
}
