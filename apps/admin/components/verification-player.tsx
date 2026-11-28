"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { route, type VerificationVideo } from "@/lib/types";
import { Icon } from "./icons";

export function VerificationPlayer({
  id,
  initialVideo,
}: {
  id: string;
  initialVideo: VerificationVideo;
}) {
  const [video, setVideo] = useState(initialVideo);
  const [failed, setFailed] = useState(false);
  const [pending, setPending] = useState(false);
  const router = useRouter();
  const available = video.kind === "local" || video.kind === "signed";
  async function reload() {
    setPending(true);
    try {
      const response = await fetch(route(`/api/verifications/${id}`), {
        cache: "no-store",
      });
      if (response.status === 401) {
        router.replace("/login?expired=1");
        return;
      }
      if (!response.ok) throw new Error("Playback unavailable");
      setVideo(await response.json());
      setFailed(false);
    } catch {
      setFailed(true);
    } finally {
      setPending(false);
    }
  }
  return (
    <section className="video-card">
      <div className="video-heading">
        <h2>
          <Icon name="video" />
          Verification video
        </h2>
        {available && (
          <button className="text-button" onClick={reload} disabled={pending}>
            <Icon name="refresh" className={pending ? "spinning" : ""} />
            {pending ? "Loading…" : "Reload video"}
          </button>
        )}
      </div>
      <div
        className={`video-stage ${available && !failed ? "" : "video-stage-empty"}`}
      >
        {available && !failed ? (
          <video
            key={`${video.url}-${pending}`}
            src={
              video.kind === "local"
                ? route(`/api/verifications/${id}/video`)
                : (video.url ?? undefined)
            }
            controls
            playsInline
            preload="metadata"
            controlsList="nodownload"
            disablePictureInPicture
            onError={() => setFailed(true)}
            aria-label="Host verification recording"
          />
        ) : (
          <div className="video-unavailable">
            <Icon name="video" width="36" height="36" />
            <h3>
              {video.kind === "expired" ? "Video removed" : "Video unavailable"}
            </h3>
            <p>
              {video.kind === "expired"
                ? "This recording was removed under the seven-day retention policy."
                : "The recording could not be loaded. Please try again."}
            </p>
            {video.kind !== "expired" && (
              <button
                className="button video-retry"
                disabled={pending}
                onClick={reload}
              >
                {pending ? "Loading…" : "Try again"}
              </button>
            )}
          </div>
        )}
      </div>
    </section>
  );
}
