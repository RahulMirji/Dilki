"use server";
import { authorizedApi } from "@/lib/api";
import { requiredInteger, publicationError } from "@/lib/commerce-write";
import type { CommerceActionState } from "@/lib/commerce";
import { revalidatePath } from "next/cache";
import { redirect, unstable_rethrow } from "next/navigation";

export async function publishPricing(
  _previous: CommerceActionState,
  form: FormData,
): Promise<CommerceActionState> {
  try {
    const codes = form.getAll("bundle_code").map(String);
    if (
      codes.length < 1 ||
      codes.length > 30 ||
      new Set(codes).size !== codes.length ||
      codes.some((code) => !/^[a-z0-9_-]{1,40}$/.test(code))
    )
      throw new Error("INVALID_INPUT");
    const numeric = (key: string) => requiredInteger(form, key);
    const payload = {
      previous_version: String(form.get("previous_version")),
      reason: String(form.get("reason") ?? "").trim(),
      voice_subunits_per_minute: numeric("voice_subunits_per_minute"),
      video_subunits_per_minute: numeric("video_subunits_per_minute"),
      voice_host_paise_per_minute: numeric("voice_host_paise_per_minute"),
      video_host_paise_per_minute: numeric("video_host_paise_per_minute"),
      message_subunits: numeric("message_subunits"),
      message_host_paise: numeric("message_host_paise"),
      free_messages: numeric("free_messages"),
      ...(form.has("messages_per_block")
        ? { messages_per_block: numeric("messages_per_block") }
        : {}),
      bundles: codes.map((code) => ({
        code,
        name: String(form.get(`${code}_name`) ?? "").trim(),
        amount_paise: numeric(`${code}_amount`),
        credited_subunits: numeric(`${code}_credit`),
      })),
    };
    await authorizedApi("pricing_write", "/commerce/publish", payload);
  } catch (error) {
    unstable_rethrow(error);
    return { error: publicationError(error) };
  }
  revalidatePath("/commerce");
  redirect(
    `/commerce?published=1&tab=${form.get("tab") === "rates" ? "rates" : "packs"}`,
  );
}
