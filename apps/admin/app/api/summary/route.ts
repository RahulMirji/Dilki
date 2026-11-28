import { cookies } from "next/headers";
import { backend, AdminApiError, sessionCookie } from "@/lib/api";
import type { Dashboard } from "@/lib/types";
export async function GET() {
  const token = (await cookies()).get(sessionCookie)?.value;
  if (!token)
    return Response.json({ error: "Unauthenticated" }, { status: 401 });
  try {
    return Response.json(await backend<Dashboard>("/dashboard", token), {
      headers: { "Cache-Control": "private, no-store" },
    });
  } catch (error) {
    return Response.json(
      { error: "Workspace unavailable" },
      { status: error instanceof AdminApiError ? error.status : 503 },
    );
  }
}
