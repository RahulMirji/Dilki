import { ApiProperty } from '@nestjs/swagger';

export class BlockedUserResponse {
  @ApiProperty({ format: 'uuid' }) user_id!: string;
  @ApiProperty({ minLength: 1 }) display_name!: string;
  @ApiProperty({
    type: String,
    nullable: true,
    description: 'A shared character avatar only; personal photos are not shown for blocked accounts.',
  })
  avatar_url!: string | null;
  @ApiProperty({ format: 'date-time' }) blocked_at!: string;
}

export class ListBlocksResponse {
  @ApiProperty({ type: [BlockedUserResponse], description: 'Newest first.' }) items!: BlockedUserResponse[];
  @ApiProperty({ type: String, nullable: true }) next_cursor!: string | null;
}
