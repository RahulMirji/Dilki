import { ApiProperty } from '@nestjs/swagger';
import { IsIn } from 'class-validator';
export class SetRoleRequest {
  @ApiProperty({ enum: ['USER', 'HOST'] }) @IsIn(['USER', 'HOST']) role!:
    | 'USER'
    | 'HOST';
}
