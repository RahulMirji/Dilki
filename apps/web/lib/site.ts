export const supportEmail = process.env.DILKI_SUPPORT_EMAIL?.trim() || "support@dilki.in";
export const operatorName = process.env.DILKI_OPERATOR_NAME?.trim();
export const grievanceEmail = process.env.DILKI_GRIEVANCE_EMAIL?.trim();
export const siteUrl = process.env.WEB_SITE_URL
  ? new URL(process.env.WEB_SITE_URL)
  : undefined;

export function emailLink(subject: string, body?: string) {
  const query = new URLSearchParams({ subject, ...(body ? { body } : {}) });
  return `mailto:${supportEmail}?${query.toString()}`;
}
