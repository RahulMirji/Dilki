export const avatarPolicy = {
  maxInputBytes: 5_000_000,
  maxOutputBytes: 100_000,
  maxDimension: 512,
  maxPixels: 20_000_000,
  types: ['image/jpeg', 'image/png', 'image/webp'],
} as const;
export const avatarPresets = ['male', 'female'].flatMap((gender) =>
  Array.from({ length: 10 }, (_, i) => ({
    id: `v1-${gender}-${String(i + 1).padStart(2, '0')}`,
    gender: gender.toUpperCase(),
  })),
);
