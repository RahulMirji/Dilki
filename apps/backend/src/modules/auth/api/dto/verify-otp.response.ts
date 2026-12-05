import { ApiProperty } from '@nestjs/swagger';
import { TokenResponse } from './refresh-session.response.js';
import { SessionStateResponse } from './session.response.js';
export class VerifyOtpResponse extends TokenResponse {
  @ApiProperty() is_new_user!: boolean;
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
