import { ApiProperty } from '@nestjs/swagger';
import { IsUUID } from 'class-validator';

export class BlockUserRequest {
  @ApiProperty({ format: 'uuid', description: 'The account to block.' })
  @IsUUID()
  user_id!: string;
}
