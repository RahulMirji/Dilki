import { cookies } from "next/headers";
import { AdminApiError, backend, sessionCookie } from "@/lib/api";
import { capabilityForRead } from "@/lib/operations";
import type { AdminProfile } from "@/lib/types";

export async function GET(
  request: Request,
  { params }: { params: Promise<{ path: string[] }> },
) {
  const token = (await cookies()).get(sessionCookie)?.value;
  const headers = {
    "Cache-Control": "private, no-store",
    "X-Content-Type-Options": "nosniff",
  };
  if (!token)
    return Response.json(
      { error: "Unauthenticated" },
      { status: 401, headers },
    );
  const segments = (await params).path;
  if (segments.some((part) => !/^[a-z0-9-]+$/i.test(part)))
    return new Response(null, { status: 404, headers });
  const url = new URL(request.url);
  const allowedQuery = new Set([
    "status",
    "q",
    "query",
    "account_status",
    "account",
    "role",
    "payment",
    "tab",
    "funds_status",
    "provider_status",
    "from",
    "to",
    "cursor",
    "limit",
  ]);
  if (
    [...url.searchParams].some(
      ([key, value]) =>
        !allowedQuery.has(key) ||
        value.length > (key === "cursor" ? 1600 : 350),
    )
  )
    return new Response(null, { status: 422, headers });
  const path = `/${segments.join("/")}${url.search}`;
  const userQuery = url.searchParams.get("query")?.trim() ?? "";
  if (
    segments.length === 1 &&
    segments[0] === "users" &&
    (userQuery.includes("+") || /^[\d\s()-]{10,}$/.test(userQuery))
  )
    return new Response(null, { status: 422, headers });
  const capability = capabilityForRead(path);
  if (!capability) return new Response(null, { status: 404, headers });
  try {
    const profile = await backend<AdminProfile>("/me", token);
    if (profile.capabilities?.[capability] !== true)
      return new Response(null, { status: 403, headers });
    return Response.json(await backend(path, token), { headers });
  } catch (error) {
    return Response.json(
      {
        error:
          error instanceof AdminApiError ? error.code : "ADMIN_UNAVAILABLE",
      },
      { status: error instanceof AdminApiError ? error.status : 503, headers },
    );
  }
}
