import { cookies } from "next/headers";
import { backend, AdminApiError, sessionCookie } from "@/lib/api";
import type { Verification } from "@/lib/types";
export async function GET(
  _request: Request,
  { params }: { params: Promise<{ id: string }> },
) {
  const token = (await cookies()).get(sessionCookie)?.value;
  if (!token)
    return Response.json({ error: "Unauthenticated" }, { status: 401 });
  const { id } = await params;
  if (!/^[a-f0-9-]{36}$/i.test(id)) return new Response(null, { status: 404 });
  try {
    const application = await backend<Verification>(
      `/verifications/${id}`,
      token,
    );
    return Response.json(application.video, {
      headers: { "Cache-Control": "private, no-store" },
    });
  } catch (error) {
    return Response.json(
      { error: "Playback unavailable" },
      { status: error instanceof AdminApiError ? error.status : 503 },
    );
  }
}
