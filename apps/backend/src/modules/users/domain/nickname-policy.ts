import { ApiError } from '../../../platform/http/api-exception.filter.js';

const segmenter = new Intl.Segmenter('en', { granularity: 'grapheme' });
// Versioned, token-based policy. Never match ordinary names by substring.
const blockedWords = new Set([
  'fuck',
  'fucker',
  'shit',
  'bitch',
  'asshole',
  'madarchod',
  'bhenchod',
  'chutiya',
  'randi',
  'चूतिया',
  'मादरचोद',
  'बहनचोद',
]);
export function validateNickname(input: string): string {
  const nickname = input.normalize('NFC').trim();
  if (!nickname || !/[\p{L}\p{Nd}]/u.test(nickname))
    throw nicknameError('PROFILE_NICKNAME_INVALID', 'EMPTY');
  if ([...segmenter.segment(nickname)].length > 20)
    throw nicknameError('PROFILE_NICKNAME_INVALID', 'TOO_LONG');
  if (!/^[\p{L}\p{M}\p{Nd}_ ]+$/u.test(nickname))
    throw nicknameError('PROFILE_NICKNAME_INVALID', 'INVALID_CHARACTERS');
  const folded = nickname.normalize('NFKC').toLowerCase();
  // Catch separated and non-ASCII contact digits, not only contiguous ASCII numbers.
  if ((folded.match(/\p{Nd}/gu)?.length ?? 0) >= 5)
    throw nicknameError('PROFILE_NICKNAME_REJECTED', 'CONTACT_INFORMATION');
  if (folded.split(/[ _]+/u).some((word) => blockedWords.has(word)))
    throw nicknameError('PROFILE_NICKNAME_REJECTED', 'PROFANITY');
  return nickname;
}
function nicknameError(code: string, reason: string) {
  return new ApiError(code, 422, {
    fields: [{ path: 'nickname', code: reason }],
  });
}
