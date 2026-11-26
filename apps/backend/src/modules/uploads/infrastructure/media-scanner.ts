import { Inject, Injectable } from '@nestjs/common';
import { connect } from 'node:net';
import { GoogleAuth } from 'google-auth-library';
import { MediaConfig } from './media-config.js';
export class UnsafeImage extends Error {
  constructor(readonly reason: string) {
    super(reason);
  }
}
export function safeSearchVerdict(
  annotation: Record<string, string>,
): 'APPROVED' | 'REJECTED' | 'NEEDS_REVIEW' {
  const likelihoods = [
    'VERY_UNLIKELY',
    'UNLIKELY',
    'POSSIBLE',
    'LIKELY',
    'VERY_LIKELY',
  ];
  if (
    ['adult', 'violence', 'racy'].some(
      (key) => !likelihoods.includes(annotation[key] ?? ''),
    )
  )
    throw new Error('Incomplete moderation');
  if (['adult', 'violence'].some((key) => annotation[key] === 'VERY_LIKELY'))
    return 'REJECTED';
  if (
    ['adult', 'violence', 'racy'].some((key) =>
      ['POSSIBLE', 'LIKELY', 'VERY_LIKELY'].includes(annotation[key] ?? ''),
    )
  )
    return 'NEEDS_REVIEW';
  return 'APPROVED';
}
@Injectable()
export class MediaScanner {
  private readonly auth = new GoogleAuth({
    scopes: ['https://www.googleapis.com/auth/cloud-platform'],
  });
  constructor(@Inject(MediaConfig) private readonly config: MediaConfig) {}
  async malware(bytes: Buffer) {
    if (this.config.scanner === 'stub') {
      // Deterministic local/test fake. Forbidden outside development by MediaConfig.
      if (bytes.includes(Buffer.from('EICAR-STANDARD-ANTIVIRUS-TEST-FILE')))
        throw new UnsafeImage('MALWARE_DETECTED');
      return;
    }
    await new Promise<void>((resolve, reject) => {
      const socket = connect({
        host: this.config.env.values.CLAMAV_HOST ?? '127.0.0.1',
        port: this.config.env.number('CLAMAV_PORT', 3310, 1, 65535),
      });
      let result = '';
      socket.setTimeout(20_000, () =>
        socket.destroy(new Error('Scanner timeout')),
      );
      socket.on('error', reject);
      socket.on('data', (chunk) => {
        result += chunk.toString();
        if (result.length > 4096)
          socket.destroy(new Error('Invalid scanner response'));
        if (result.includes('\0')) {
          socket.end();
          if (/ FOUND\0/.test(result))
            reject(new UnsafeImage('MALWARE_DETECTED'));
          else if (/: OK\0/.test(result)) resolve();
          else reject(new Error('Scanner failed'));
        }
      });
      socket.on('end', () => {
        if (!result.includes('\0'))
          reject(new Error('Incomplete scanner response'));
      });
      socket.on('connect', () => {
        socket.write('zINSTREAM\0');
        for (let offset = 0; offset < bytes.length; offset += 65536) {
          const chunk = bytes.subarray(offset, offset + 65536),
            size = Buffer.alloc(4);
          size.writeUInt32BE(chunk.length);
          socket.write(size);
          socket.write(chunk);
        }
        socket.write(Buffer.alloc(4));
      });
    });
  }
  async moderate(
    bytes: Buffer,
  ): Promise<'APPROVED' | 'REJECTED' | 'NEEDS_REVIEW'> {
    if (this.config.moderation === 'stub') return 'APPROVED';
    const client = await this.auth.getClient();
    const response = await client.request<{
      responses?: Array<{
        safeSearchAnnotation?: Record<string, string>;
        error?: unknown;
      }>;
    }>({
      url: 'https://vision.googleapis.com/v1/images:annotate',
      method: 'POST',
      timeout: 20_000,
      retry: false,
      data: {
        requests: [
          {
            image: { content: bytes.toString('base64') },
            features: [{ type: 'SAFE_SEARCH_DETECTION' }],
          },
        ],
      },
    });
    const result = response.data.responses?.[0];
    if (result?.error || !result?.safeSearchAnnotation)
      throw new Error('Moderation unavailable');
    return safeSearchVerdict(result.safeSearchAnnotation);
  }
}
