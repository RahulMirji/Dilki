import { ApiProperty } from '@nestjs/swagger';

export class GetShellSummaryResponse {
  @ApiProperty() nickname!: string;
  @ApiProperty() public_id!: string;
  @ApiProperty({ type: String, format: 'uuid', nullable: true }) host_id!: string | null;
  @ApiProperty({ type: String, nullable: true }) avatar_url!: string | null;
  @ApiProperty({ type: 'integer', minimum: 0 }) diamond_balance!: number;
  @ApiProperty({ type: 'integer', minimum: 0 }) diamond_balance_subunits!: number;
  @ApiProperty({ type: 'integer', minimum: 1 }) subunits_per_diamond!: number;
  @ApiProperty({ type: 'integer', minimum: 0, nullable: true })
  available_earnings!: number | null;
  @ApiProperty() is_approved_host!: boolean;
  @ApiProperty({ type: 'integer', minimum: 0 }) unread_chats!: number;
}
