import { ApiPropertyOptional } from '@nestjs/swagger';
import { IsString, Length, ValidateIf } from 'class-validator';

export class LogoutRequest {
  @ApiPropertyOptional({
    minLength: 20,
    maxLength: 512,
    description:
      'Revokes the token family even when the access token has expired. Older clients may use a valid bearer token instead.',
  })
  @ValidateIf((_, value) => value !== undefined)
  @IsString()
  @Length(20, 512)
  refresh_token?: string;
}
