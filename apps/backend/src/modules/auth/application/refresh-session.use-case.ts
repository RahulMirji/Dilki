import { Inject, Injectable } from '@nestjs/common';
import { SessionRepository } from './ports.js';
import { TokenIssuer } from './ports.js';
import type { ClientContext } from './ports.js';

@Injectable()
export class RefreshSessionUseCase {
  constructor(
    @Inject(SessionRepository) private readonly sessions: SessionRepository,
    @Inject(TokenIssuer) private readonly signer: TokenIssuer,
  ) {}
  async execute(token: string, ctx: ClientContext) {
    return this.signer.pair(await this.sessions.refresh(token, ctx));
  }
}
