import { ApiProperty } from '@nestjs/swagger';

export class BlockUserResponse {
  @ApiProperty({ format: 'uuid' }) user_id!: string;
  @ApiProperty({ format: 'date-time', description: 'When the block was first saved; repeats keep the original time.' })
  blocked_at!: string;
}
