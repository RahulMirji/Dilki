import { ApiProperty } from '@nestjs/swagger';
import { IsIn } from 'class-validator';
import { genders, type Gender } from '../../application/ports.js';

export class SetGenderRequest {
  @ApiProperty({ enum: [...genders] })
  @IsIn(genders)
  gender!: Gender;
}
