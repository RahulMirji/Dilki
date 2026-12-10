import type { Pool, PoolClient } from "pg";
import { financialHash } from "./admin-financial-query.js";

export const KYC_DOCUMENT_LIMIT = 3;
export const KYC_DOCUMENT_BYTES = 5_000_000;
export type KycManifestDocument = {
  id: string;
  revision: number;
  upload_id: string;
  object_key: string | null;
  byte_size: number | null;
  sha256: string | null;
  status: string | null;
  purged_at: Date | null;
  url: string | null;
  purpose: string | null;
  total: string;
};
export async function kycManifest(
  reader: Pool | PoolClient,
  account: string,
  revision: number,
) {
  const { rows } = await reader.query<KycManifestDocument>(
    `SELECT d.id,d.revision,d.upload_id,a.object_key,a.byte_size,a.sha256,a.status,a.purged_at,a.url,a.purpose,count(*) OVER()::text total
  FROM host_kyc_documents d LEFT JOIN media_assets a ON a.id=d.upload_id AND a.user_id=d.account_id
  WHERE d.account_id=$1::uuid AND d.revision=$2 ORDER BY d.created_at,d.id LIMIT $3`,
    [account, revision, KYC_DOCUMENT_LIMIT + 1],
  );
  const total = Number(rows[0]?.total ?? 0),
    bounded = total <= KYC_DOCUMENT_LIMIT;
  const available = (row: KycManifestDocument) =>
    row.purpose === "KYC_DOCUMENT" &&
    row.status === "APPROVED" &&
    !row.purged_at &&
    row.url === null &&
    row.object_key === `kyc/${row.upload_id}.webp` &&
    typeof row.byte_size === "number" &&
    row.byte_size > 0 &&
    row.byte_size <= KYC_DOCUMENT_BYTES &&
    typeof row.sha256 === "string" &&
    /^[a-f0-9]{64}$/.test(row.sha256);
  const token = financialHash({
    account,
    revision,
    total,
    documents: rows.map((row) => ({
      id: row.id,
      upload_id: row.upload_id,
      object_key: row.object_key,
      byte_size: row.byte_size,
      sha256: row.sha256,
      status: row.status,
      purged_at: row.purged_at,
      url: row.url,
      purpose: row.purpose,
    })),
  });
  return {
    rows: bounded ? rows : [],
    token,
    total,
    limit: KYC_DOCUMENT_LIMIT,
    available: bounded && total > 0 && rows.every(available),
    documentAvailable: available,
  };
}
