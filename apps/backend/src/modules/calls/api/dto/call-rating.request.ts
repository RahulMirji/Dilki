import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  ArrayMaxSize,
  ArrayUnique,
  IsArray,
  IsBoolean,
  IsIn,
  IsInt,
  IsOptional,
  IsString,
  Max,
  MaxLength,
  Min,
} from "class-validator";
export class CallRatingRequest {
  @ApiProperty({ type: "integer", minimum: 1, maximum: 5 })
  @IsInt()
  @Min(1)
  @Max(5)
  stars!: number;
  @ApiPropertyOptional({
    type: [String],
    enum: ["FRIENDLY", "GREAT_VOICE", "POLITE"],
  })
  @IsOptional()
  @IsArray()
  @ArrayMaxSize(3)
  @ArrayUnique()
  @IsIn(["FRIENDLY", "GREAT_VOICE", "POLITE"], { each: true })
  tags?: string[];
  @ApiPropertyOptional({ maxLength: 500 })
  @IsOptional()
  @IsString()
  @MaxLength(500)
  comment?: string;
  @ApiPropertyOptional() @IsOptional() @IsBoolean() add_favorite?: boolean;
  @ApiPropertyOptional({
    description: "Friends are unavailable; true is rejected.",
  })
  @IsOptional()
  @IsBoolean()
  add_friend?: boolean;
}
