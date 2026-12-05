import { ApiProperty } from '@nestjs/swagger';
import { IsBoolean } from 'class-validator';

export class SavePermissionsRequest {
  @ApiProperty() @IsBoolean() camera!: boolean;
  @ApiProperty() @IsBoolean() microphone!: boolean;
  @ApiProperty() @IsBoolean() notifications!: boolean;
}
