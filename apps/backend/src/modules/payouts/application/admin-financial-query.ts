import { createHash } from "node:crypto";
import { isUUID, isISO8601 } from "class-validator";
import { ApiError } from "../../../platform/http/api-exception.filter.js";

export const financialInvalid = () => new ApiError("VALIDATION_FAILED", 422);
export function financialUuid(value: string) {
  if (typeof value !== "string" || !isUUID(value)) throw financialInvalid();
  return value.toLowerCase();
}
export function financialReason(value: string) {
  if (typeof value !== "string" || !value.trim() || value.trim().length > 350)
    throw financialInvalid();
  return value.trim();
}
export function financialHash(value: unknown) {
  return createHash("sha256").update(JSON.stringify(value)).digest("hex");
}
export function financialDate(value?: string) {
  if (value === undefined) return null;
  if (
    typeof value !== "string" ||
    value.length > 40 ||
    !/(Z|[+-]\d{2}:\d{2})$/.test(value) ||
    !isISO8601(value, { strict: true, strictSeparator: true }) ||
    !Number.isFinite(Date.parse(value))
  )
    throw financialInvalid();
  return new Date(value).toISOString();
}
export function financialLimit(value?: number) {
  const limit = value === undefined ? 25 : Number(value);
  if (!Number.isInteger(limit) || limit < 1 || limit > 50)
    throw financialInvalid();
  return limit;
}
export function financialSearch(value?: string) {
  if (value === undefined) return "";
  if (
    typeof value !== "string" ||
    value.length > 80 ||
    /[\u0000-\u001f]/.test(value)
  )
    throw financialInvalid();
  return value.trim();
}
export function financialCursor(value: string | undefined, filter: unknown) {
  if (!value) return null;
  try {
    if (value.length > 1600 || !/^[A-Za-z0-9_-]+$/.test(value))
      throw new Error();
    const decoded = JSON.parse(Buffer.from(value, "base64url").toString());
    if (
      decoded.v !== 1 ||
      decoded.filter !== financialHash(filter) ||
      !isUUID(decoded.id) ||
      typeof decoded.at !== "string" ||
      !Number.isFinite(Date.parse(decoded.at))
    )
      throw new Error();
    return { at: new Date(decoded.at).toISOString(), id: decoded.id as string };
  } catch {
    throw financialInvalid();
  }
}
export function nextFinancialCursor(
  filter: unknown,
  at: Date | string,
  id: string,
) {
  return Buffer.from(
    JSON.stringify({
      v: 1,
      filter: financialHash(filter),
      at: new Date(at).toISOString(),
      id,
    }),
  ).toString("base64url");
}
export function financialLike(value: string) {
  return `%${value.replace(/[\\%_]/g, "\\$&")}%`;
}
