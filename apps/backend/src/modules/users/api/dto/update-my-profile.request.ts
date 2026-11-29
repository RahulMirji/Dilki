import { ApiPropertyOptional } from "@nestjs/swagger";
import {
  ArrayMaxSize,
  ArrayMinSize,
  ArrayUnique,
  IsArray,
  IsString,
  IsUUID,
  MaxLength,
  ValidateIf,
} from "class-validator";

/** Only editable profile fields. Omitted fields retain their saved values. */
export class UpdateMyProfileRequest {
  @ApiPropertyOptional({ maxLength: 200 })
  @ValidateIf((_, value) => value !== undefined)
  @IsString()
  @MaxLength(200)
  nickname?: string;

  @ApiPropertyOptional({ example: "KA", maxLength: 3 })
  @ValidateIf((_, value) => value !== undefined)
  @IsString()
  @MaxLength(3)
  state?: string;

  @ApiPropertyOptional({
    type: [String],
    minItems: 1,
    maxItems: 8,
    uniqueItems: true,
    description: "At most five languages for users, eight for approved hosts.",
  })
  @ValidateIf((_, value) => value !== undefined)
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(8)
  @ArrayUnique()
  @IsString({ each: true })
  languages?: string[];

  @ApiPropertyOptional({
    type: String,
    format: "uuid",
    nullable: true,
    description:
      "An approved avatar upload owned by this account; null removes the photo.",
  })
  @ValidateIf((_, value) => value !== undefined && value !== null)
  @IsUUID()
  avatar_upload_id?: string | null;

  @ApiPropertyOptional({
    description: "A character avatar from the account's confirmed gender catalogue. Cannot be combined with avatar_upload_id.",
  })
  @ValidateIf((_, value) => value !== undefined)
  @IsString()
  @MaxLength(40)
  avatar_preset_id?: string;
}
