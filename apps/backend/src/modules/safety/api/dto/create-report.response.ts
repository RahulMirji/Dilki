import { ApiProperty } from '@nestjs/swagger';

export class CreateReportResponse {
  @ApiProperty({ example: 'R-7K2M9QXH4D', description: 'Stable case reference shown to the reporter.' })
  case_id!: string;
}

export class ReportTargetPerson {
  @ApiProperty({ format: 'uuid' }) id!: string;
  @ApiProperty({ minLength: 1 }) name!: string;
}

export class GetReportTargetResponse {
  @ApiProperty({ type: ReportTargetPerson }) target!: ReportTargetPerson;
}
