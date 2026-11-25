import { createPrivateKey, createPublicKey, randomBytes, createHash } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { Inject, Injectable } from '@nestjs/common';
import { SignJWT, jwtVerify } from 'jose';
import { TokenIssuer } from '../application/ports.js';
import { Environment } from '../../../platform/config/environment.js';
import { ApiError } from '../../../platform/http/api-exception.filter.js';
import type { Credentials, SessionRecord, UserRecord } from '../application/ports.js';

export function refreshSecret() {
  return randomBytes(32).toString('base64url');
}
export function tokenHash(token: string) {
  return createHash('sha256').update(token).digest('hex');
}

@Injectable()
export class TokenSigner extends TokenIssuer {
  private readonly privateKey;
  private readonly publicKey;
  constructor(@Inject(Environment) private readonly env: Environment) {
    super();
    this.privateKey = createPrivateKey(readFileSync(env.path('JWT_PRIVATE_KEY_PATH')));
    this.publicKey = createPublicKey(readFileSync(env.path('JWT_PUBLIC_KEY_PATH')));
    if (
      this.privateKey.asymmetricKeyDetails?.namedCurve !== 'prime256v1' ||
      !createPublicKey(this.privateKey)
        .export({ type: 'spki', format: 'der' })
        .equals(this.publicKey.export({ type: 'spki', format: 'der' }))
    ) {
      throw new Error('Invalid or mismatched ES256 signing keys');
    }
  }
  async access(user: UserRecord, session: SessionRecord) {
    return new SignJWT({
      sid: session.id,
      role: user.role,
      status: user.status,
      device_id: session.device_id,
    })
      .setProtectedHeader({ alg: 'ES256', kid: this.env.required('JWT_KEY_ID') })
      .setSubject(user.id)
      .setIssuer(this.env.required('JWT_ISSUER'))
      .setAudience(this.env.required('JWT_AUDIENCE'))
      .setIssuedAt()
      .setExpirationTime(Math.floor(Date.now() / 1000) + this.env.number('ACCESS_TOKEN_TTL_S', 900))
      .sign(this.privateKey);
  }
  async pair(credentials: Credentials) {
    return {
      access_token: await this.access(credentials.user, credentials.session),
      refresh_token: credentials.refreshToken,
      token_type: 'Bearer',
      expires_in: this.env.number('ACCESS_TOKEN_TTL_S', 900),
    };
  }
  async verify(token: string) {
    try {
      const { payload, protectedHeader } = await jwtVerify(token, this.publicKey, {
        algorithms: ['ES256'],
        issuer: this.env.required('JWT_ISSUER'),
        audience: this.env.required('JWT_AUDIENCE'),
        requiredClaims: ['sub', 'sid', 'device_id', 'iat', 'exp'],
      });
      if (protectedHeader.kid !== this.env.required('JWT_KEY_ID')) throw new Error('Unknown signing key');
      return payload;
    } catch (error) {
      throw new ApiError(
        (error as { code?: string }).code === 'ERR_JWT_EXPIRED'
          ? 'AUTH_TOKEN_EXPIRED'
          : 'AUTH_UNAUTHENTICATED',
        401,
      );
    }
  }
}
