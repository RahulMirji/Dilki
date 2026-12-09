import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
export class HelpCategoryResponse {
  @ApiProperty() id!: string;
  @ApiProperty() title!: string;
  @ApiProperty() icon!: string;
}
export class HelpArticleResponse {
  @ApiProperty() id!: string;
  @ApiProperty() category!: string;
  @ApiProperty() question!: string;
  @ApiProperty() answer!: string;
}
export class HelpContentResponse {
  @ApiProperty({ type: [HelpCategoryResponse] })
  categories!: HelpCategoryResponse[];
  @ApiProperty({ type: [HelpArticleResponse] })
  articles!: HelpArticleResponse[];
  @ApiProperty() content_version!: string;
  @ApiProperty() content_language!: string;
}
export class HelplineResponse {
  @ApiProperty({ enum: ["EMERGENCY", "HELPLINE"] }) kind!: string;
  @ApiProperty() label!: string;
  @ApiProperty() number!: string;
}
export class SafetyContentResponse {
  @ApiProperty() region!: string;
  @ApiProperty({ type: [HelplineResponse] }) helplines!: HelplineResponse[];
  @ApiProperty() note!: string;
  @ApiProperty() content_version!: string;
}
export class CompanyResponse {
  @ApiProperty() name!: string;
}
export class EmailContactResponse {
  @ApiProperty() email!: string;
}
export class LegalLinkResponse {
  @ApiProperty() type!: string;
  @ApiProperty() title!: string;
}
export class AppInfoContentResponse {
  @ApiProperty({ type: CompanyResponse }) company!: CompanyResponse;
  @ApiProperty({ type: [LegalLinkResponse] }) legal!: LegalLinkResponse[];
  @ApiPropertyOptional({ type: EmailContactResponse })
  support?: EmailContactResponse;
  @ApiPropertyOptional({ type: EmailContactResponse })
  grievance_officer?: EmailContactResponse;
  @ApiPropertyOptional() latest_version?: string;
  @ApiPropertyOptional() licences_url?: string;
  @ApiPropertyOptional() test_content?: boolean;
}
