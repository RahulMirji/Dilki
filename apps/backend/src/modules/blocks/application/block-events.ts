import { Injectable, Logger } from '@nestjs/common';

export interface BlockCommitted {
  blockerId: string;
  blockedId: string;
  blockedAt: Date;
}
export type BlockCommittedHandler = (event: BlockCommitted) => Promise<void> | void;

/**
 * In-process notification after a new block row commits. Calls subscribes to end an active call
 * between the pair. Delivery is best effort inside the API process that saved the block: a
 * handler failure is logged and never undoes the block, and other API instances are not told.
 */
@Injectable()
export class BlockEvents {
  private readonly logger = new Logger('BlockEvents');
  private readonly handlers = new Set<BlockCommittedHandler>();

  /** Returns a function that removes the handler. */
  onBlockCommitted(handler: BlockCommittedHandler): () => void {
    this.handlers.add(handler);
    return () => this.handlers.delete(handler);
  }

  async emit(event: BlockCommitted): Promise<void> {
    for (const handler of [...this.handlers]) {
      try {
        await handler(event);
      } catch (error) {
        this.logger.error({ error: error instanceof Error ? error.name : 'unknown' }, 'Block handler failed');
      }
    }
  }
}
