import { ApiProperty } from '@nestjs/swagger';
export class SendOtpResponse {
  @ApiProperty({ type: 'integer' }) resend_after!: number;
  @ApiProperty({ type: 'integer' }) expires_in!: number;
  @ApiProperty({ format: 'date-time' }) resend_at!: string;
  @ApiProperty({ format: 'date-time' }) expires_at!: string;
  @ApiProperty({ format: 'date-time' }) server_time!: string;
}
