import { Inject, Injectable } from "@nestjs/common";
import { GoogleAuth } from "google-auth-library";
import { Environment } from "../../../platform/config/environment.js";
import { execFile } from "node:child_process";
import { promisify } from "node:util";

export class PushSendError extends Error {
  constructor(readonly result: "INVALID_TOKEN" | "PERMANENT" | "RETRY") {
    super(result);
  }
}

/** Keyless ADC authentication. Neither credentials nor device tokens are logged. */
@Injectable()
export class FcmCallSender {
  private readonly auth = new GoogleAuth({
    scopes: ["https://www.googleapis.com/auth/firebase.messaging"],
  });
  private credential?: Promise<string>;
  private credentialUntil = 0;
  private readonly androidPackage: string;
  constructor(@Inject(Environment) private readonly env: Environment) {
    if (env.values.FCM_LOCAL_GCLOUD === "true" && env.appEnv !== "local")
      throw new Error("FCM_LOCAL_GCLOUD requires APP_ENV local");
    this.androidPackage =
      env.values.FCM_ANDROID_PACKAGE ?? "in.dilki.mobile.dev";
    if (
      !/^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$/.test(
        this.androidPackage,
      )
    )
      throw new Error("Invalid FCM_ANDROID_PACKAGE");
  }

  private accessToken(): Promise<string> {
    if (this.credential && Date.now() < this.credentialUntil)
      return this.credential;
    this.credentialUntil = Date.now() + 45 * 60_000;
    this.credential = (async () => {
      if (this.env.values.FCM_LOCAL_GCLOUD === "true") {
        const project = this.env.required("FIREBASE_PROJECT_ID");
        const { stdout } = await promisify(execFile)(
          "gcloud",
          [
            "auth",
            "print-access-token",
            `--impersonate-service-account=dilki-call-push@${project}.iam.gserviceaccount.com`,
            `--project=${project}`,
            "--quiet",
          ],
          { timeout: 10_000, maxBuffer: 16_384 },
        );
        if (!stdout.trim()) throw new PushSendError("RETRY");
        return stdout.trim();
      }
      const client = await this.auth.getClient();
      const access = await client.getAccessToken();
      if (!access.token) throw new PushSendError("RETRY");
      return access.token;
    })().catch(() => {
      this.credential = undefined;
      this.credentialUntil = 0;
      throw new PushSendError("RETRY");
    });
    return this.credential;
  }

  async send(token: string, data: Record<string, string>, expiresAt: Date) {
    const access = await this.accessToken();
    const sent = Date.now();
    const ttl = Math.max(0, Math.floor((expiresAt.getTime() - sent) / 1000));
    if (ttl < 1) return false;
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${this.env.required("FIREBASE_PROJECT_ID")}/messages:send`,
      {
        method: "POST",
        headers: {
          authorization: `Bearer ${access}`,
          "content-type": "application/json",
          "x-goog-user-project": this.env.required("FIREBASE_PROJECT_ID"),
        },
        body: JSON.stringify({
          message: {
            token,
            data: { ...data, sent_at_ms: String(sent) },
            // Incoming calls are time-sensitive, user-visible data messages. Cancellation is silent.
            android: {
              priority: data.event === "incoming" ? "high" : "normal",
              ttl: `${Math.min(30, ttl)}s`,
              restricted_package_name: this.androidPackage,
            },
          },
        }),
        signal: AbortSignal.timeout(5000),
      },
    );
    if (response.ok) return true;
    if (response.status === 401) {
      this.credential = undefined;
      this.credentialUntil = 0;
    }
    const body = (await response.json().catch(() => ({}))) as {
      error?: { details?: { errorCode?: string }[] };
    };
    const code = body.error?.details?.find(
      (detail) => detail.errorCode,
    )?.errorCode;
    if (code === "UNREGISTERED") throw new PushSendError("INVALID_TOKEN");
    // INVALID_ARGUMENT can indicate our payload, not a bad device token. Never revoke it blindly.
    if (response.status === 400 || response.status === 404)
      throw new PushSendError("PERMANENT");
    throw new PushSendError("RETRY");
  }

  /** Chat uses a generic native notification and never places message text or names in FCM. */
  async sendChat(
    token: string,
    data: {
      schema: "1";
      event: "chat";
      chat_id: string;
      recipient_session_id: string;
      kind: string;
    },
  ) {
    if (this.env.values.CHAT_PUSH_ENABLED !== "true") return false;
    const project = this.env.required("FIREBASE_PROJECT_ID");
    const access = await this.accessToken();
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${project}/messages:send`,
      {
        method: "POST",
        headers: {
          authorization: `Bearer ${access}`,
          "content-type": "application/json",
          "x-goog-user-project": project,
        },
        body: JSON.stringify({
          message: {
            token,
            data: {
              schema: data.schema,
              event: data.event,
              chat_id: data.chat_id,
              recipient_session_id: data.recipient_session_id,
              kind: data.kind,
              sent_at_ms: String(Date.now()),
            },
            android: {
              priority: "normal",
              ttl: "86400s",
              restricted_package_name: this.androidPackage,
              collapse_key: `chat:${data.chat_id}`,
            },
          },
        }),
        signal: AbortSignal.timeout(5000),
      },
    );
    if (response.ok) return true;
    if (response.status === 401) {
      this.credential = undefined;
      this.credentialUntil = 0;
    }
    const body = (await response.json().catch(() => ({}))) as {
      error?: { details?: { errorCode?: string }[] };
    };
    const code = body.error?.details?.find(
      (detail) => detail.errorCode,
    )?.errorCode;
    if (code === "UNREGISTERED") throw new PushSendError("INVALID_TOKEN");
    // A payload rejection must not revoke an otherwise valid device registration.
    if (response.status === 400 || response.status === 404)
      throw new PushSendError("PERMANENT");
    throw new PushSendError("RETRY");
  }
}
