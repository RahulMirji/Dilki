import { AuthError } from '../../modules/auth/index.js';
import { ArgumentsHost, Catch, ExceptionFilter, HttpException } from '@nestjs/common';
import type { FastifyReply, FastifyRequest } from 'fastify';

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
          ? new ApiError(error.code)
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
    if (failure.retryAfter !== null) reply.header('Retry-After', failure.retryAfter);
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
  LEGAL_NOT_FOUND: ['This document is not available.', 'यह दस्तावेज़ उपलब्ध नहीं है।'],
  LEGAL_VERSION_MISMATCH: [
    'The terms changed. Please read the latest version.',
    'शर्तें बदल गई हैं। कृपया नया संस्करण पढ़ें।',
  ],
  AUTH_OTP_INVALID: ['That code is not correct. Try again.', 'कोड सही नहीं है। फिर से कोशिश करें।'],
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
};
function message(code: string, language: unknown): string {
  const hi = typeof language === 'string' && language.startsWith('hi');
  return (
    messages[code]?.[hi ? 1 : 0] ??
    (hi
      ? 'अनुरोध पूरा नहीं हो सका। फिर कोशिश करें।'
      : 'We could not complete that request. Please try again.')
  );
}
