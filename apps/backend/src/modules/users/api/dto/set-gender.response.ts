import { ApiProperty } from '@nestjs/swagger';
import { SessionStateResponse } from '../../../auth/api/dto/session.response.js';

export class SetGenderResponse {
  @ApiProperty({ type: SessionStateResponse }) session!: SessionStateResponse;
}
