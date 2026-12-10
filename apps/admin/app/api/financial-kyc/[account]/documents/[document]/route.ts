import { cookies } from "next/headers";
import { AdminApiError, backend, backendUrl, sessionCookie } from "@/lib/api";
import { uuid } from "@/lib/operations";
import type { AdminProfile } from "@/lib/types";

export async function GET(
  request: Request,
  { params }: { params: Promise<{ account: string; document: string }> },
) {
  const headers = new Headers({
    "Cache-Control": "private, no-store, max-age=0",
    "X-Content-Type-Options": "nosniff",
    "Content-Disposition": 'inline; filename="kyc-document.webp"',
  });
  const token = (await cookies()).get(sessionCookie)?.value;
  if (!token) return new Response(null, { status: 401, headers });
  const { account, document } = await params;
  const revision = new URL(request.url).searchParams.get("revision");
  if (
    !uuid(account) ||
    !uuid(document) ||
    !revision ||
    !/^[1-9]\d{0,9}$/.test(revision) ||
    Number(revision) > 2147483647
  )
    return new Response(null, { status: 422, headers });
  try {
    const profile = await backend<AdminProfile>("/me", token);
    if (!profile.capabilities?.kyc_review)
      return new Response(null, { status: 403, headers });
    const upstream = await fetch(
      backendUrl(
        `/payouts/kyc/${account}/documents/${document}?revision=${revision}`,
      ),
      {
        headers: { Authorization: `Bearer ${token}` },
        cache: "no-store",
        signal: AbortSignal.any([request.signal, AbortSignal.timeout(10_000)]),
      },
    );
    if (!upstream.ok)
      return new Response(null, { status: upstream.status, headers });
    if (upstream.headers.get("content-type")?.split(";")[0] !== "image/webp")
      return new Response(null, { status: 502, headers });
    const content = await upstream.arrayBuffer();
    if (content.byteLength < 1 || content.byteLength > 5_000_000)
      return new Response(null, { status: 502, headers });
    headers.set("Content-Type", "image/webp");
    headers.set("Content-Length", String(content.byteLength));
    return new Response(content, { headers });
  } catch (error) {
    return new Response(null, {
      status: error instanceof AdminApiError ? error.status : 503,
      headers,
    });
  }
}
