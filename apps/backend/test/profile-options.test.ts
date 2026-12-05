import 'reflect-metadata';
import { test } from 'node:test';
import assert from 'node:assert/strict';
import type { StorageProvider } from '../src/modules/uploads/infrastructure/storage.provider.js';
const storage = {
  publicUrl: (key: string) => 'https://cdn.test/' + key,
} as StorageProvider;
import {
  GetProfileOptionsUseCase,
  profileLocale,
} from '../src/modules/users/application/get-profile-options.use-case.js';
import {
  profileLanguages,
  profileLocales,
  profileStates,
} from '../src/modules/users/domain/profile-options.catalogue.js';

test('profile reference choices have unique stable codes and complete supported translations', () => {
  for (const [rows, size] of [
    [profileLanguages, 12],
    [profileStates, 36],
  ] as const) {
    assert.equal(rows.length, size);
    assert.equal(new Set(rows.map((row) => row.code)).size, size);
    for (const row of rows)
      for (const locale of profileLocales)
        assert(row.names[locale].trim().length > 0, `${row.code}:${locale}`);
  }
});

test('profile options preserve product limits and choice codes across all app languages', () => {
  const get = new GetProfileOptionsUseCase(storage);
  const baseline = get.execute('en').options;
  assert.deepEqual(baseline.nickname, { max_length: 20 });
  assert.deepEqual(baseline.date_of_birth, { min_age: 18, max_age: 100 });
  assert.equal(baseline.languages.min, 1);
  assert.equal(baseline.languages.max, 5);
  const names = {
    en: 'Karnataka',
    hi: 'कर्नाटक',
    kn: 'ಕರ್ನಾಟಕ',
    ta: 'கர்நாடகா',
    te: 'కర్ణాటక',
  };
  for (const locale of profileLocales) {
    const result = get.execute(locale, 'MALE');
    assert.equal(result.locale, locale);
    assert.deepEqual(
      result.options.states.map((row) => row.code),
      baseline.states.map((row) => row.code),
    );
    assert.deepEqual(
      result.options.languages.options.map((row) => row.code),
      baseline.languages.options.map((row) => row.code),
    );
    assert.equal(
      result.options.states.find((row) => row.code === 'KA')!.name,
      names[locale],
    );
    assert.equal(result.options.avatar.presets.length, 10);
    assert.equal(result.options.avatar.max_input_bytes, 5_000_000);
    assert.equal(result.options.avatar.max_bytes, 100_000);
    assert.equal(Object.hasOwn(result.options, 'referral'), false);
  }
});

test('profile locale negotiates supported weighted languages and falls back to English', () => {
  for (const [header, expected] of [
    [undefined, 'en'],
    ['', 'en'],
    ['fr-FR', 'en'],
    ['  HI-IN, en;q=0.5', 'hi'],
    ['kn_IN', 'kn'],
    ['ta-IN;q=0.9', 'ta'],
    ['te', 'te'],
    ['en-US', 'en'],
    ['mr-IN, hi-IN;q=0.9, en;q=0.8', 'hi'],
    ['hi;q=0.1, kn;q=0.9', 'kn'],
  ] as const) {
    assert.equal(profileLocale(header), expected);
  }
});

test('a response cannot mutate later profile options', () => {
  const get = new GetProfileOptionsUseCase(storage);
  const response = get.execute('en').options;
  response.states[0].name = 'Karnataka';
  response.languages.options.pop();
  assert.equal(
    get.execute('en').options.states[0].name,
    'Andaman & Nicobar Islands',
  );
  assert.equal(get.execute('en').options.languages.options.length, 12);
});


test('avatar options expose only the confirmed gender and none before selection', () => {
  const get = new GetProfileOptionsUseCase(storage);
  for (const gender of ['MALE', 'FEMALE'] as const) {
    const avatar = get.execute('en', gender).options.avatar;
    assert.equal(avatar.gender, gender);
    assert.equal(avatar.presets.length, 10);
    assert(avatar.presets.every((preset) => preset.gender === gender));
  }
  assert.equal(get.execute('en', null).options.avatar.presets.length, 0);
});

test('approved host profile editing uses its existing eight-language limit', () => {
  const get = new GetProfileOptionsUseCase(storage);
  assert.equal(get.execute('en', 'FEMALE', 'HOST').options.languages.max, 8);
  assert.equal(get.execute('en', 'FEMALE', 'USER').options.languages.max, 5);
});
