// Public interface for other modules (calls, discovery, later matching and chat).
export * from './blocks.module.js';
export { BlockEvents, type BlockCommitted, type BlockCommittedHandler } from './application/block-events.js';
export { InteractionGuard, isBlockedPair } from './application/interaction-guard.js';
