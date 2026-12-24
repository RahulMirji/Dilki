import { AuthError } from '../../modules/auth/index.js';
import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
} from '@nestjs/common';
import type { FastifyReply, FastifyRequest } from 'fastify';
import { nonPayoutMessage } from './non-payout-messages.js';

export class ApiError extends Error {
  constructor(
    readonly code: string,
    readonly status = 422,
    readonly details: Record<string, unknown> | null = null,
    readonly retryAfter: number | null = null,
  ) {
    super(code);
  }
}

@Catch()
export class ApiExceptionFilter implements ExceptionFilter {
  catch(error: unknown, host: ArgumentsHost) {
    const reply = host.switchToHttp().getResponse<FastifyReply>();
    const request = host.switchToHttp().getRequest<FastifyRequest>();
    let failure =
      error instanceof ApiError
        ? error
        : error instanceof AuthError
          ? new ApiError(error.code, error.status)
          : new ApiError('SERVER_ERROR', 500);
    const databaseError = error as { code?: string; name?: string };
    if (
      [
        'P1001',
        'P1002',
        'P1008',
        'P1017',
        'P2024',
        'ECONNREFUSED',
        'ETIMEDOUT',
        'ECONNRESET',
      ].includes(databaseError?.code ?? '')
    ) {
      failure = new ApiError('SERVICE_UNAVAILABLE', 503, null, 5);
    }
    if (error instanceof HttpException)
      failure = new ApiError(
        error.getStatus() === 404 ? 'NOT_FOUND' : 'BAD_REQUEST',
        error.getStatus(),
      );
    const status = (error as { statusCode?: number })?.statusCode;
    if (!(error instanceof ApiError) && [400, 413, 415].includes(status ?? 0)) {
      failure = new ApiError(
        status === 413
          ? 'PAYLOAD_TOO_LARGE'
          : status === 415
            ? 'UNSUPPORTED_MEDIA_TYPE'
            : 'BAD_REQUEST',
        status,
      );
    }
    if (failure.status >= 500)
      request.log.error(
        {
          code: failure.code,
          database_code: /^P\d{4}$/.test(databaseError?.code ?? '')
            ? databaseError.code
            : undefined,
          request_id: request.id,
        },
        'Request failed',
      );
    if (failure.retryAfter !== null)
      reply.header('Retry-After', failure.retryAfter);
    reply.code(failure.status).send({
      error: {
        code: failure.code,
        message: message(failure.code, request.headers['accept-language']),
        request_id: request.id,
        retry_after: failure.retryAfter,
        details: failure.details,
      },
    });
  }
}

const messages: Record<string, [string, string]> = {
  TEAM_ACCESS_REQUIRED: [
    'This test environment is limited to approved team accounts.',
    'यह परीक्षण केवल स्वीकृत टीम खातों के लिए उपलब्ध है।',
  ],
  CHAT_UNAVAILABLE: ['Chat is not available for this account.', 'इस खाते के लिए चैट उपलब्ध नहीं है।'],
  CHAT_NOT_FOUND: ['This conversation is not available.', 'यह बातचीत उपलब्ध नहीं है।'],
  CHAT_HOST_NOT_ACCEPTING: ['This conversation cannot accept new messages.', 'इस बातचीत में नए संदेश नहीं भेजे जा सकते।'],
  CHAT_REQUEST_PENDING: ['Accept this message request before replying.', 'जवाब देने से पहले इस संदेश अनुरोध को स्वीकार करें।'],
  CHAT_REQUEST_EXPIRED: ['This message request has expired.', 'इस संदेश अनुरोध की समय सीमा समाप्त हो गई है।'],
  CHAT_MESSAGE_NOT_FOUND: ['This message is not available.', 'यह संदेश उपलब्ध नहीं है।'],
  CHAT_RATE_LIMITED: ['Too many messages. Try again shortly.', 'बहुत सारे संदेश भेजे गए। थोड़ी देर बाद फिर कोशिश करें।'],
  QUICK_MATCH_NO_HOSTS_AVAILABLE: ['No hosts are available for this call right now. Try again shortly.', 'अभी इस कॉल के लिए कोई होस्ट उपलब्ध नहीं है। थोड़ी देर में फिर कोशिश करें।'],
  QUICK_MATCH_CANCELLED: ['This match was cancelled.', 'यह मैच रद्द कर दिया गया है।'],
  QUICK_MATCH_EXPIRED: ['This matching attempt expired. Start a new match.', 'मैच खोजने का समय समाप्त हो गया। नया मैच शुरू करें।'],
  QUICK_MATCH_BUSY: ['Available hosts are being matched. Please try again shortly.', 'उपलब्ध होस्ट के मैच हो रहे हैं। थोड़ी देर में फिर कोशिश करें।'],
  HOST_LANGUAGES_INVALID: ['Choose languages from the list.', 'सूची में से भाषाएँ चुनें।'],
  HOST_CURSOR_INVALID: ['Refresh the host list and try again.', 'होस्ट की सूची रीफ़्रेश करके फिर कोशिश करें।'],
  HOST_NOT_FOUND: ['This host is not available.', 'यह होस्ट उपलब्ध नहीं है।'],
  PROFILE_NICKNAME_INVALID: [
    'Use up to 20 letters, numbers, spaces or underscores.',
    '20 अक्षरों तक का नाम लिखें; अंक, स्पेस और अंडरस्कोर मान्य हैं।',
  ],
  PROFILE_NICKNAME_REJECTED: [
    'Keep contact details and abusive words out of your nickname.',
    'नाम में संपर्क जानकारी और अपमानजनक शब्द न लिखें।',
  ],
  PROFILE_DOB_INVALID: ['Enter a valid date of birth.', 'जन्मतिथि सही लिखें।'],
  PROFILE_STATE_INVALID: [
    'Choose a state from the list.',
    'सूची में से राज्य चुनें।',
  ],
  PROFILE_LANGUAGES_INVALID: [
    'Choose one to five different languages.',
    'एक से पाँच अलग भाषाएँ चुनें।',
  ],
  PROFILE_AVATAR_INVALID: [
    'Choose an approved photo or a character avatar.',
    'स्वीकृत फ़ोटो या अवतार चुनें।',
  ],
  UPLOAD_SIZE_INVALID: [
    'The photo size does not match the upload.',
    'फ़ोटो का आकार अपलोड से मेल नहीं खाता।',
  ],
  UPLOAD_CHECKSUM_INVALID: [
    'The upload could not be verified. Try again.',
    'अपलोड सत्यापित नहीं हुआ। फिर कोशिश करें।',
  ],
  UPLOAD_URL_EXPIRED: [
    'Start a new upload to try again.',
    'फिर कोशिश करने के लिए नया अपलोड शुरू करें।',
  ],

  USER_GENDER_LOCKED: [
    'Your confirmed gender cannot be changed.',
    'पुष्टि किया गया लिंग बदला नहीं जा सकता।',
  ],
  LEGAL_ACCEPTANCE_REQUIRED: [
    'Please accept the current terms first.',
    'पहले मौजूदा शर्तें स्वीकार करें।',
  ],
  USER_ONBOARDING_STATE_INVALID: [
    'Your account setup needs to be checked. Please contact support.',
    'आपके खाते की जानकारी जाँचनी होगी। कृपया सहायता से संपर्क करें।',
  ],
  LEGAL_NOT_FOUND: [
    'This document is not available.',
    'यह दस्तावेज़ उपलब्ध नहीं है।',
  ],
  LEGAL_VERSION_MISMATCH: [
    'The terms changed. Please read the latest version.',
    'शर्तें बदल गई हैं। कृपया नया संस्करण पढ़ें।',
  ],
  AUTH_OTP_INVALID: [
    'That code is not correct. Try again.',
    'कोड सही नहीं है। फिर से कोशिश करें।',
  ],
  AUTH_OTP_EXPIRED: ['Request a new code.', 'नया कोड मँगाएँ।'],
  AUTH_OTP_LOCKED: [
    'Too many wrong codes. Try again later.',
    'बहुत अधिक गलत कोड। बाद में कोशिश करें।',
  ],
  AUTH_OTP_RATE_LIMITED: [
    'Please wait before trying again.',
    'फिर कोशिश करने से पहले प्रतीक्षा करें।',
  ],
  AUTH_OTP_SEND_FAILED: [
    'We could not confirm your SMS. Please try again later.',
    'SMS की पुष्टि नहीं हो सकी। बाद में कोशिश करें।',
  ],
  AUTH_UNAUTHENTICATED: ['Please sign in again.', 'कृपया फिर से साइन इन करें।'],
  VALIDATION_FAILED: ['Check the highlighted fields.', 'दिए गए विवरण जाँचें।'],
  BLOCK_SELF: ['You cannot block yourself.', 'आप ख़ुद को ब्लॉक नहीं कर सकते।'],
  BLOCK_TARGET_NOT_FOUND: ['This account is not available.', 'यह खाता उपलब्ध नहीं है।'],
  BLOCK_CURSOR_INVALID: ['Refresh the list and try again.', 'सूची रीफ़्रेश करके फिर कोशिश करें।'],
  INTERACTION_BLOCKED: ['You cannot contact this account.', 'आप इस खाते से संपर्क नहीं कर सकते।'],
  REPORT_SELF: ['You cannot report yourself.', 'आप ख़ुद की रिपोर्ट नहीं कर सकते।'],
  REPORT_TARGET_NOT_FOUND: ['This account is not available.', 'यह खाता उपलब्ध नहीं है।'],
  REPORT_CONTEXT_UNSUPPORTED: [
    'Reports from here are not available yet. Report from their profile.',
    'यहाँ से रिपोर्ट अभी उपलब्ध नहीं है। प्रोफ़ाइल से रिपोर्ट करें।',
  ],
  REPORT_EVIDENCE_UNSUPPORTED: [
    'Screenshots cannot be attached yet.',
    'स्क्रीनशॉट अभी जोड़े नहीं जा सकते।',
  ],
  IDEMPOTENCY_KEY_REUSED: ['Start the report again.', 'रिपोर्ट फिर से शुरू करें।'],
  NOTIFICATION_PREFERENCE_LOCKED: ['This alert stays on.', 'यह अलर्ट चालू रहता है।'],
  NOTIFICATION_PREFERENCE_UNKNOWN: ['Update the app to change this setting.', 'यह सेटिंग बदलने के लिए ऐप अपडेट करें।'],
  QUIET_HOURS_EMPTY: ['Choose different start and end times.', 'शुरू और खत्म का अलग समय चुनें।'],
};
function message(code: string, language: unknown): string {
  const translated = nonPayoutMessage(code, language);
  if (translated !== undefined) return translated;
  const hi = typeof language === 'string' && language.startsWith('hi');
  return (
    messages[code]?.[hi ? 1 : 0] ??
    (hi
      ? 'अनुरोध पूरा नहीं हो सका। फिर कोशिश करें।'
      : 'We could not complete that request. Please try again.')
  );
}
