import { SetMetadata } from '@nestjs/common';
export const Public = () => SetMetadata('public', true);
export const RestrictedAllowed = () => SetMetadata('restrictedAllowed', true);
export const publicRoutes = new Set([
  'GET /v1/health/live',
  'GET /v1/health/ready',
  'GET /v1/config',
  'GET /v1/legal/:type',
  'POST /v1/auth/otp/send',
  'POST /v1/auth/otp/verify',
  'POST /v1/auth/refresh',
  'POST /v1/auth/logout',
]);
