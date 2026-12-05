import { cookies } from "next/headers";
import { backendUrl, sessionCookie } from "@/lib/api";
export async function GET(
  request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const token = (await cookies()).get(sessionCookie)?.value;
  if (!token) return new Response(null, { status: 401 });
  const { id } = await params;
  if (!/^[a-f0-9-]{36}$/i.test(id)) return new Response(null, { status: 404 });
  try {
    const range = request.headers.get("range");
    const upstream = await fetch(backendUrl(`/verifications/${id}/video`), {
      headers: {
        Authorization: `Bearer ${token}`,
        ...(range ? { Range: range } : {}),
      },
      cache: "no-store",
      signal: request.signal,
    });
    const headers = new Headers({ "Cache-Control": "private, no-store" });
    for (const key of [
      "Content-Type",
      "Content-Length",
      "Content-Range",
      "Accept-Ranges",
    ]) {
      const value = upstream.headers.get(key);
      if (value) headers.set(key, value);
    }
    return new Response(upstream.body, { status: upstream.status, headers });
  } catch {
    return new Response(null, { status: 503 });
  }
}
