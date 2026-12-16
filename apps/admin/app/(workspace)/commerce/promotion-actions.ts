"use server";
import { authorizedApi } from "@/lib/api";
import { requiredInteger, publicationError } from "@/lib/commerce-write";
import type { CommerceActionState } from "@/lib/commerce";
import { revalidatePath } from "next/cache";
import { redirect, unstable_rethrow } from "next/navigation";

export async function publishPromotion(
  _previous: CommerceActionState,
  form: FormData,
): Promise<CommerceActionState> {
  try {
    const n = (key: string) => requiredInteger(form, key);
    const rawEnd = String(form.get("ends_at") ?? "").trim();
    if (
      rawEnd &&
      (!Number.isFinite(Date.parse(rawEnd)) ||
        !/(Z|[+-]\d{2}:\d{2})$/i.test(rawEnd))
    )
      throw new Error("INVALID_INPUT");
    const segments = String(form.get("segments") ?? "")
      .split(",")
      .filter(Boolean);
    if (segments.some((value) => !/^\d+$/.test(value)))
      throw new Error("INVALID_INPUT");
    const payload = {
      previous_version: String(form.get("previous_version")),
      reason: String(form.get("reason") ?? "").trim(),
      percent: n("percent"),
      segments: segments.map(Number),
      min_paise: n("min_paise"),
      max_discount_paise: n("max_discount_paise"),
      daily_budget_paise: n("daily_budget_paise"),
      ttl_hours: n("ttl_hours"),
      bundle_codes: String(form.get("bundle_codes") ?? "")
        .split(",")
        .filter(Boolean),
      ends_at: rawEnd ? new Date(rawEnd).toISOString() : null,
    };
    await authorizedApi(
      "pricing_write",
      "/commerce/promotions/publish",
      payload,
    );
  } catch (error) {
    unstable_rethrow(error);
    return { error: publicationError(error) };
  }
  revalidatePath("/commerce");
  redirect("/commerce?published=promotion&tab=offers");
}
export async function pausePromotion(
  _previous: CommerceActionState,
  form: FormData,
): Promise<CommerceActionState> {
  try {
    const id = String(form.get("id")),
      paused = String(form.get("paused"));
    if (!/^[a-f0-9-]{36}$/i.test(id) || !["true", "false"].includes(paused))
      throw new Error("INVALID_INPUT");
    await authorizedApi("pricing_write", `/commerce/promotions/${id}/pause`, {
      paused: paused === "true",
      reason: String(form.get("reason") ?? "").trim(),
    });
  } catch (error) {
    unstable_rethrow(error);
    return { error: publicationError(error) };
  }
  revalidatePath("/commerce");
  redirect("/commerce?published=promotion&tab=offers");
}
