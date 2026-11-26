import { Inject, Injectable } from '@nestjs/common';
import {
  S3Client,
  PutObjectCommand,
  GetObjectCommand,
  HeadObjectCommand,
  DeleteObjectCommand,
} from '@aws-sdk/client-s3';
import { getSignedUrl } from '@aws-sdk/s3-request-presigner';
import { createHmac, timingSafeEqual } from 'node:crypto';
import { mkdir, readFile, writeFile, unlink, stat } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { backendRoot } from '../../../platform/config/environment.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import { MediaConfig } from './media-config.js';
import { avatarPolicy } from '../domain/avatar-policy.js';

@Injectable()
export class StorageProvider {
  private readonly s3?: S3Client;
  constructor(@Inject(MediaConfig) readonly config: MediaConfig) {
    const env = config.env;
    if (!config.local)
      this.s3 = new S3Client({
        region: 'auto',
        endpoint: env.required('R2_ENDPOINT'),
        maxAttempts: 2,
        requestHandler: { connectionTimeout: 3000, requestTimeout: 20000 },
        credentials: {
          accessKeyId: env.required('R2_ACCESS_KEY_ID'),
          secretAccessKey: env.required('R2_SECRET_ACCESS_KEY'),
        },
        requestChecksumCalculation: 'WHEN_REQUIRED',
        responseChecksumValidation: 'WHEN_REQUIRED',
      });
  }
  publicUrl(key: string) {
    this.safeKey(key);
    if (!key.startsWith('presets/')) throw new Error('Only shared presets are public');
    return this.config.publicBase + '/' + key;
  }
  avatarUrl(id: string) {
    if (!/^[a-f0-9-]{36}$/.test(id)) throw new ApiError('UPLOAD_INVALID', 422);
    return `${this.config.apiBase}/uploads/${id}/image`;
  }
  private safeKey(key: string) {
    if (!/^(quarantine|avatars|presets)\/[a-zA-Z0-9-]+\.(bin|webp)$/.test(key))
      throw new ApiError('UPLOAD_INVALID', 422);
  }
  private path(key: string) {
    this.safeKey(key);
    return resolve(this.config.root, key);
  }
  private bucket(key: string) {
    return this.config.env.required(
      key.startsWith('presets/')
        ? 'R2_PUBLIC_BUCKET'
        : key.startsWith('avatars/')
          ? 'R2_AVATAR_BUCKET'
          : 'R2_QUARANTINE_BUCKET',
    );
  }
  async sign(id: string, key: string, type: string, size: number, checksum: string, expires: Date) {
    const headers: Record<string, string> = {
      'Content-Type': type,
      'Content-Length': String(size),
      'If-None-Match': '*',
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
        IfNoneMatch: '*',
      }),
      {
        expiresIn: 300,
        signableHeaders: new Set(['content-type', 'content-length', 'if-none-match']),
      },
    );
    return { url, headers };
  }
  private token(id: string, expires: number, checksum: string) {
    return createHmac('sha256', this.config.env.required('OTP_HMAC_KEY'))
      .update(`local-media:v1:${id}:${expires}:${checksum}`)
      .digest('hex');
  }
  verifyLocal(id: string, expires: string, token: string, checksum: string) {
    if (
      !this.config.local ||
      !/^\d{13}$/.test(expires) ||
      Number(expires) < Date.now() ||
      !/^[a-f0-9]{64}$/.test(token)
    )
      throw new ApiError('UPLOAD_URL_EXPIRED', 403);
    if (
      !timingSafeEqual(
        Buffer.from(token, 'hex'),
        Buffer.from(this.token(id, Number(expires), checksum), 'hex'),
      )
    )
      throw new ApiError('UPLOAD_INVALID', 403);
  }
  async putLocal(key: string, bytes: Buffer) {
    const path = this.path(key);
    await mkdir(dirname(path), { recursive: true, mode: 0o700 });
    try {
      await writeFile(path, bytes, { flag: 'wx', mode: 0o600 });
    } catch (error) {
      if ((error as NodeJS.ErrnoException).code === 'EEXIST')
        throw new ApiError('UPLOAD_ALREADY_EXISTS', 409);
      throw error;
    }
  }
  async size(key: string) {
    if (this.config.local) {
      try {
        return (await stat(this.path(key))).size;
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code === 'ENOENT') return null;
        throw error;
      }
    }
    try {
      return (
        (await this.s3!.send(new HeadObjectCommand({ Bucket: this.bucket(key), Key: key })))
          .ContentLength ?? null
      );
    } catch (error) {
      if ((error as { $metadata?: { httpStatusCode: number } }).$metadata?.httpStatusCode === 404)
        return null;
      throw error;
    }
  }
  async read(key: string, publicObject = false): Promise<Buffer> {
    this.safeKey(key);
    if (publicObject && !key.startsWith('presets/')) throw new ApiError('NOT_FOUND', 404);
    if (this.config.local) {
      const path = key.startsWith('presets/')
        ? resolve(backendRoot, '../../packages/media/avatars', key.slice('presets/'.length))
        : this.path(key);
      try {
        const size = (await stat(path)).size;
        if (size > avatarPolicy.maxInputBytes) throw new ApiError('UPLOAD_TOO_LARGE', 413);
        return await readFile(path);
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code === 'ENOENT')
          throw new ApiError('NOT_FOUND', 404);
        throw error;
      }
    }
    let response;
    try {
      response = await this.s3!.send(
        new GetObjectCommand({ Bucket: this.bucket(key), Key: key }),
      );
    } catch (error) {
      const s3Error = error as { name?: string; $metadata?: { httpStatusCode?: number } };
      if (s3Error.$metadata?.httpStatusCode === 404 || s3Error.name === 'NoSuchKey')
        throw new ApiError('NOT_FOUND', 404);
      throw error;
    }
    if (!response.Body || (response.ContentLength ?? Infinity) > avatarPolicy.maxInputBytes)
      throw new ApiError('UPLOAD_TOO_LARGE', 413);
    const chunks: Buffer[] = [];
    let length = 0;
    for await (const chunk of response.Body as AsyncIterable<Uint8Array>) {
      length += chunk.length;
      if (length > avatarPolicy.maxInputBytes) {
        (response.Body as { destroy?: () => void }).destroy?.();
        throw new ApiError('UPLOAD_TOO_LARGE', 413);
      }
      chunks.push(Buffer.from(chunk));
    }
    return Buffer.concat(chunks);
  }
  async publish(key: string, bytes: Buffer) {
    this.safeKey(key);
    if (this.config.local) {
      const path = this.path(key);
      await mkdir(dirname(path), { recursive: true, mode: 0o700 });
      try {
        await writeFile(path, bytes, { flag: 'wx', mode: 0o600 });
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== 'EEXIST') throw error;
        if (!(await readFile(path)).equals(bytes)) throw new Error('Published media is immutable');
      }
      return;
    }
    try {
      await this.s3!.send(
        new PutObjectCommand({
          Bucket: this.bucket(key),
          Key: key,
          Body: bytes,
          ContentType: 'image/webp',
          IfNoneMatch: '*',
          CacheControl: key.startsWith('presets/')
            ? 'public, max-age=31536000, immutable'
            : 'private, no-store',
        }),
      );
    } catch (error) {
      if ((error as { $metadata?: { httpStatusCode: number } }).$metadata?.httpStatusCode !== 412)
        throw error;
      if (!(await this.read(key, false)).equals(bytes))
        throw new Error('Published media is immutable');
    }
  }
  async removeRaw(key: string) {
    if (!key.startsWith('quarantine/')) throw new Error('Only original uploads can be purged');
    if (this.config.local) {
      try {
        await unlink(this.path(key));
      } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== 'ENOENT') throw error;
      }
    } else await this.s3!.send(new DeleteObjectCommand({ Bucket: this.bucket(key), Key: key }));
  }
}
