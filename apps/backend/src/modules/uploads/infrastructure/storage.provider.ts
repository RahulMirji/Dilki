import { Inject, Injectable } from "@nestjs/common";
import {
  S3Client,
  PutObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  DeleteObjectCommand,
} from "@aws-sdk/client-s3";
import { getSignedUrl } from "@aws-sdk/s3-request-presigner";
import { createHmac, timingSafeEqual } from "node:crypto";
import { mkdir, readFile, writeFile, unlink, stat } from "node:fs/promises";
import { dirname, resolve } from "node:path";
import { backendRoot } from "../../../platform/config/environment.js";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { MediaConfig } from "./media-config.js";
import { avatarPolicy } from "../domain/avatar-policy.js";
import { verificationPolicy } from "../../verification/domain/verification-policy.js";

@Injectable()
export class StorageProvider {
  private readonly s3?: S3Client;
  constructor(@Inject(MediaConfig) readonly config: MediaConfig) {
    const env = config.env;
    if (!config.local && ((env.values.PAYOUTS_MODE && env.values.PAYOUTS_MODE !== 'disabled') || env.values.R2_KYC_BUCKET)) {
      const bucket = env.required('R2_KYC_BUCKET');
      if (['R2_PUBLIC_BUCKET', 'R2_AVATAR_BUCKET', 'R2_VERIFICATION_BUCKET', 'R2_QUARANTINE_BUCKET']
        .some(key => env.values[key] === bucket)) throw new Error('Financial documents require a separate private R2_KYC_BUCKET');
    }
    if (!config.local)
      this.s3 = new S3Client({
        region: "auto",
        endpoint: env.required("R2_ENDPOINT"),
        maxAttempts: 2,
        requestHandler: { connectionTimeout: 3000, requestTimeout: 20000 },
        credentials: {
          accessKeyId: env.required("R2_ACCESS_KEY_ID"),
          secretAccessKey: env.required("R2_SECRET_ACCESS_KEY"),
        },
        requestChecksumCalculation: "WHEN_REQUIRED",
        responseChecksumValidation: "WHEN_REQUIRED",
      });
  }
  publicUrl(key: string) {
    this.safeKey(key);
    if (!key.startsWith("presets/"))
      throw new Error("Only shared presets are public");
    return this.config.publicBase + "/" + key;
  }
  avatarUrl(id: string) {
    if (!/^[a-f0-9-]{36}$/.test(id)) throw new ApiError("UPLOAD_INVALID", 422);
    return `${this.config.apiBase}/uploads/${id}/image`;
  }
  private safeKey(key: string) {
    if (
      !/^(quarantine\/[a-zA-Z0-9-]+\.bin|(?:avatars|presets)\/[a-zA-Z0-9-]+\.webp|kyc\/[a-fA-F0-9]{8}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{4}-[a-fA-F0-9]{12}\.webp|(?:verification|verification-videos)\/[a-zA-Z0-9-]+\.mp4)$/.test(
        key,
      )
    )
      throw new ApiError("UPLOAD_INVALID", 422);
  }
  private path(key: string) {
    this.safeKey(key);
    return resolve(this.config.root, key);
  }
  private bucket(key: string) {
    return this.config.env.required(
      key.startsWith("presets/")
        ? "R2_PUBLIC_BUCKET"
        : key.startsWith('kyc/')
          ? 'R2_KYC_BUCKET'
        : this.isVerification(key)
          ? "R2_VERIFICATION_BUCKET"
          : key.startsWith("avatars/")
            ? "R2_AVATAR_BUCKET"
            : "R2_QUARANTINE_BUCKET",
    );
  }
  private isVerification(key: string) {
    return (
      key.startsWith("verification/") || key.startsWith("verification-videos/")
    );
  }
  async sign(
    id: string,
    key: string,
    type: string,
    size: number,
    checksum: string,
    expires: Date,
  ) {
    const headers: Record<string, string> = {
      "Content-Type": type,
      "Content-Length": String(size),
      "If-None-Match": "*",
    };
    if (this.config.local) {
      const token = this.token(id, expires.getTime(), checksum);
      return {
        url: `${this.config.apiBase}/uploads/${id}/content?expires=${expires.getTime()}&token=${token}`,
        headers,
      };
    }
    const url = await getSignedUrl(
      this.s3!,
      new PutObjectCommand({
        Bucket: this.bucket(key),
        Key: key,
        ContentType: type,
        ContentLength: size,
        IfNoneMatch: "*",
      }),
      {
        expiresIn: 300,
        signableHeaders: new Set([
          "content-type",
          "content-length",
          "if-none-match",
        ]),
      },
    );
    return { url, headers };
  }
  private token(id: string, expires: number, checksum: string) {
    return createHmac("sha256", this.config.env.required("OTP_HMAC_KEY"))
      .update(`local-media:v1:${id}:${expires}:${checksum}`)
      .digest("hex");
  }
  verifyLocal(id: string, expires: string, token: string, checksum: string) {
    if (
      !this.config.local ||
      !/^\d{13}$/.test(expires) ||
      Number(expires) < Date.now() ||
      !/^[a-f0-9]{64}$/.test(token)
    )
      throw new ApiError("UPLOAD_URL_EXPIRED", 403);
    if (
      !timingSafeEqual(
        Buffer.from(token, "hex"),
        Buffer.from(this.token(id, Number(expires), checksum), "hex"),
      )
    )
      throw new ApiError("UPLOAD_INVALID", 403);
  }
  async putLocal(key: string, bytes: Buffer) {
    const path = this.path(key);
    await mkdir(dirname(path), { recursive: true, mode: 0o700 });
    try {
      await writeFile(path, bytes, { flag: "wx", mode: 0o600 });
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === "EEXIST")
        throw new ApiError("UPLOAD_ALREADY_EXISTS", 409);
      throw error;
    }
  }
  async size(key: string) {
    if (this.config.local) {
      try {
        return (await stat(this.path(key))).size;
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code === "ENOENT") return null;
        throw error;
      }
    }
    try {
      return (
        (
          await this.s3!.send(
            new HeadObjectCommand({ Bucket: this.bucket(key), Key: key }),
          )
        ).ContentLength ?? null
      );
    } catch (error) {
      if (
        (error as { $metadata?: { httpStatusCode: number } }).$metadata
          ?.httpStatusCode === 404
      )
        return null;
      throw error;
    }
  }
  async read(
    key: string,
    publicObject = false,
    maxBytes: number = avatarPolicy.maxInputBytes,
    signal?: AbortSignal,
  ): Promise<Buffer> {
    signal?.throwIfAborted();
    this.safeKey(key);
    if (publicObject && !key.startsWith("presets/"))
      throw new ApiError("NOT_FOUND", 404);
    if (this.config.local) {
      const path = key.startsWith("presets/")
        ? resolve(
            backendRoot,
            "../../packages/media/avatars",
            key.slice("presets/".length),
          )
        : this.path(key);
      try {
        const size = (await stat(path)).size;
        if (size > maxBytes) throw new ApiError("UPLOAD_TOO_LARGE", 413);
        return await readFile(path);
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code === "ENOENT")
          throw new ApiError("NOT_FOUND", 404);
        throw error;
      }
    }
    let response;
    try {
      response = await this.s3!.send(
        new GetObjectCommand({ Bucket: this.bucket(key), Key: key }),
        { abortSignal: signal },
      );
    } catch (error) {
      const s3Error = error as {
        name?: string;
        $metadata?: { httpStatusCode?: number };
      };
      if (
        s3Error.$metadata?.httpStatusCode === 404 ||
        s3Error.name === "NoSuchKey"
      )
        throw new ApiError("NOT_FOUND", 404);
      throw error;
    }
    if (!response.Body || (response.ContentLength ?? Infinity) > maxBytes)
      throw new ApiError("UPLOAD_TOO_LARGE", 413);
    const chunks: Buffer[] = [];
    let length = 0;
    const abort = () => (response.Body as { destroy?: () => void }).destroy?.();
    signal?.addEventListener("abort", abort, { once: true });
    try {
      for await (const chunk of response.Body as AsyncIterable<Uint8Array>) {
        signal?.throwIfAborted();
        length += chunk.length;
        if (length > maxBytes) {
          (response.Body as { destroy?: () => void }).destroy?.();
          throw new ApiError("UPLOAD_TOO_LARGE", 413);
        }
        chunks.push(Buffer.from(chunk));
      }
      signal?.throwIfAborted();
      return Buffer.concat(chunks);
    } finally {
      signal?.removeEventListener("abort", abort);
    }
  }
  async publish(key: string, bytes: Buffer) {
    this.safeKey(key);
    const deadline = this.isVerification(key) || key.startsWith('kyc/')
      ? AbortSignal.timeout(15_000)
      : undefined;
    if (this.config.local) {
      const path = this.path(key);
      await mkdir(dirname(path), { recursive: true, mode: 0o700 });
      try {
        await writeFile(path, bytes, { flag: "wx", mode: 0o600 });
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== "EEXIST") throw error;
        if (!(await readFile(path)).equals(bytes))
          throw new Error("Published media is immutable");
      }
      return;
    }
    try {
      await this.s3!.send(
        new PutObjectCommand({
          Bucket: this.bucket(key),
          Key: key,
          Body: bytes,
          ContentType: this.isVerification(key) ? "video/mp4" : "image/webp",
          IfNoneMatch: "*",
          CacheControl: key.startsWith("presets/")
            ? "public, max-age=31536000, immutable"
            : "private, no-store",
        }),
        { abortSignal: deadline },
      );
    } catch (error) {
      if (
        (error as { $metadata?: { httpStatusCode: number } }).$metadata
          ?.httpStatusCode !== 412
      )
        throw error;
      if (
        !(
          await this.read(
            key,
            false,
            this.isVerification(key)
              ? verificationPolicy.maxBytes
              : avatarPolicy.maxInputBytes,
            deadline,
          )
        ).equals(bytes)
      )
        throw new Error("Published media is immutable");
    }
  }
  async removeRaw(key: string) {
    if (!key.startsWith("quarantine/"))
      throw new Error("Only original uploads can be purged");
    if (this.config.local) {
      try {
        await unlink(this.path(key));
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
      }
    } else
      await this.s3!.send(
        new DeleteObjectCommand({ Bucket: this.bucket(key), Key: key }),
      );
  }
  /** Account erasure accepts only private, owned media; shared presets are never removed. */
  async removeAccountMedia(key: string) {
    this.safeKey(key);
    if (key.startsWith("presets/")) throw new Error("Shared presets cannot be erased");
    if (this.config.local) {
      try { await unlink(this.path(key)); }
      catch (error) {
        if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
      }
    } else {
      await this.s3!.send(new DeleteObjectCommand({ Bucket: this.bucket(key), Key: key }),
        { abortSignal: AbortSignal.timeout(20_000) });
    }
  }
  async removeVerification(key: string) {
    this.safeKey(key);
    if (!this.isVerification(key))
      throw new Error("Expected private verification object");
    if (this.config.local) {
      try {
        await unlink(this.path(key));
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== "ENOENT") throw error;
      }
    } else
      await this.s3!.send(
        new DeleteObjectCommand({ Bucket: this.bucket(key), Key: key }),
      );
  }
  async reviewerLocation(key: string, deadline: Date | null = null) {
    this.safeKey(key);
    if (!this.isVerification(key))
      throw new Error("Expected private verification object");
    const signingDate = new Date(Math.floor(Date.now() / 1000) * 1000);
    const expiresIn =
      deadline === null
        ? 300
        : Math.min(
            300,
            Math.floor((deadline.getTime() - signingDate.getTime()) / 1000),
          );
    if (expiresIn < 1)
      throw new ApiError("HOST_VERIFICATION_MEDIA_EXPIRED", 410);
    const location = this.config.local
      ? this.path(key)
      : await getSignedUrl(
          this.s3!,
          new GetObjectCommand({ Bucket: this.bucket(key), Key: key }),
          { expiresIn, signingDate },
        );
    return {
      location,
      expires_in: this.config.local ? null : expiresIn,
      expires_at: this.config.local
        ? null
        : new Date(signingDate.getTime() + expiresIn * 1000).toISOString(),
      deletion_due_at: deadline?.toISOString() ?? null,
    };
  }
}
