import { ApiProperty } from '@nestjs/swagger';
import { IsString, MaxLength } from 'class-validator';
export class CheckNicknameRequest {
  @ApiProperty({ example: 'Aarav_22', maxLength: 200 })
  @IsString()
  @MaxLength(200)
  nickname!: string;
}
