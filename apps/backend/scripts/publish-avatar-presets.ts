import { readFile } from 'node:fs/promises';
import { resolve } from 'node:path';
import sharp from 'sharp';
import {
  backendRoot,
  loadEnvironment,
} from '../src/platform/config/environment.js';
import { avatarPresets } from '../src/modules/uploads/domain/avatar-policy.js';
import { MediaConfig } from '../src/modules/uploads/infrastructure/media-config.js';
import { StorageProvider } from '../src/modules/uploads/infrastructure/storage.provider.js';

const config = new MediaConfig(loadEnvironment()),
  storage = new StorageProvider(config);
for (const preset of avatarPresets) {
  const bytes = await readFile(
    resolve(backendRoot, '../../packages/media/avatars', preset.id + '.webp'),
  );
  const metadata = await sharp(bytes).metadata();
  if (
    bytes.length > 100_000 ||
    metadata.format !== 'webp' ||
    metadata.width !== 512 ||
    metadata.height !== 512 ||
    metadata.exif ||
    metadata.xmp
  )
    throw new Error('Invalid preset: ' + preset.id);
  if (!config.local) await storage.publish(`presets/${preset.id}.webp`, bytes);
}
console.log(
  `Validated 20 avatar presets${config.local ? ' for local serving' : ' and published immutable bucket objects'}.`,
);
