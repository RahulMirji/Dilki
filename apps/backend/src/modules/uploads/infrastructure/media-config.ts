import { Inject, Injectable } from '@nestjs/common';
import { resolve } from 'node:path';
import { backendRoot, Environment } from '../../../platform/config/environment.js';

@Injectable()
export class MediaConfig {
  readonly local: boolean;
  readonly root: string;
  readonly publicBase: string;
  readonly apiBase: string;
  readonly scanner: 'stub' | 'clamav';
  readonly moderation: 'stub' | 'vision';
  constructor(@Inject(Environment) readonly env: Environment) {
    const development = ['local', 'test'].includes(env.appEnv);
    const driver = env.values.MEDIA_STORAGE_DRIVER ?? (development ? 'local' : 'r2');
    if (!['local', 'r2'].includes(driver) || (!development && driver === 'local'))
      throw new Error('Invalid MEDIA_STORAGE_DRIVER');
    this.local = driver === 'local';
    this.root = resolve(backendRoot, env.values.MEDIA_LOCAL_ROOT ?? '.local/media');
    this.apiBase = (env.values.MEDIA_API_BASE_URL ?? 'http://10.0.2.2:8080/v1').replace(/\/$/, '');
    this.publicBase = (
      env.values.MEDIA_PUBLIC_BASE_URL ??
      (this.local ? this.apiBase + '/media' : env.required('MEDIA_PUBLIC_BASE_URL'))
    ).replace(/\/$/, '');
    for (const value of [this.apiBase, this.publicBase]) {
      const url = new URL(value);
      if (
        url.search ||
        url.hash ||
        url.username ||
        url.password ||
        (!development && url.protocol !== 'https:') ||
        !['http:', 'https:'].includes(url.protocol)
      )
        throw new Error('Media base URLs must be stable HTTP(S) URLs without query parameters');
    }
    const scanner = env.values.MEDIA_SCANNER ?? (development ? 'stub' : 'clamav');
    const moderation = env.values.MEDIA_MODERATION ?? (development ? 'stub' : 'vision');
    if (!['stub', 'clamav'].includes(scanner) || (!development && scanner === 'stub'))
      throw new Error('Invalid MEDIA_SCANNER');
    if (!['stub', 'vision'].includes(moderation) || (!development && moderation === 'stub'))
      throw new Error('Invalid MEDIA_MODERATION');
    this.scanner = scanner as typeof this.scanner;
    this.moderation = moderation as typeof this.moderation;
    if (!this.local) {
      const endpoint = new URL(env.required('R2_ENDPOINT'));
      if (
        endpoint.protocol !== 'https:' ||
        endpoint.username ||
        endpoint.password ||
        endpoint.search ||
        endpoint.hash
      )
        throw new Error('Invalid R2_ENDPOINT');
      for (const key of [
        'R2_ACCESS_KEY_ID',
        'R2_SECRET_ACCESS_KEY',
        'R2_QUARANTINE_BUCKET',
        'R2_PUBLIC_BUCKET',
        'R2_AVATAR_BUCKET',
        'R2_VERIFICATION_BUCKET',
      ])
        env.required(key);
      if (
        new Set([
          env.values.R2_QUARANTINE_BUCKET,
          env.values.R2_PUBLIC_BUCKET,
          env.values.R2_AVATAR_BUCKET,
          env.values.R2_VERIFICATION_BUCKET,
        ]).size !== 4
      )
        throw new Error('Quarantine, private avatars, verification videos and public presets require separate buckets');
    }
  }
}
