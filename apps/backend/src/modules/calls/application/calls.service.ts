import { CallRatingsService } from './call-ratings.service.js';
import { Inject, Injectable, Logger, type OnModuleInit, type OnModuleDestroy } from "@nestjs/common";
import { ApiError } from "../../../platform/http/api-exception.filter.js";
import { CallConfig } from "../infrastructure/call-config.js";
import { PrismaCallsRepository } from "../infrastructure/prisma-calls.repository.js";
import type {
  CallActor,
  CallRecord,
  VideoRequestRecord,
} from "../domain/call-session.js";
import { CallRtc } from "./ports.js";
import { StorageProvider } from "../../uploads/infrastructure/storage.provider.js";
import { BlockEvents } from "../../blocks/index.js";
import { UsageBilling } from '../../wallet/application/usage-billing.service.js';

@Injectable()
export class CallsService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(CallsService.name);
  private stopBlocks?: () => void;
  constructor(
    @Inject(PrismaCallsRepository)
    private readonly calls: PrismaCallsRepository,
    @Inject(CallRtc) private readonly rtc: CallRtc,
    @Inject(CallConfig) private readonly config: CallConfig,
    @Inject(StorageProvider) private readonly storage: StorageProvider,
    @Inject(BlockEvents) private readonly blocks: BlockEvents,
    @Inject(UsageBilling) readonly billing:UsageBilling,
    @Inject(CallRatingsService) private readonly ratings:CallRatingsService,
  ) {}
  onModuleInit() {
    this.stopBlocks = this.blocks.onBlockCommitted(async ({ blockerId, blockedId }) => {
      for (const original of await this.calls.between(blockerId, blockedId)) {
        const call = await this.calls.enforceBlocks(original.id);
        if (call.state === "ENDED") await this.cleanup(call);
      }
    });
  }
  onModuleDestroy() { this.stopBlocks?.(); }
  enabled(userId: string) {
    return this.config.allows(userId)||(this.billing.wallet.admits(userId)&&Boolean(this.config.rtc));
  }
  pairEnabled(a: string, b: string) {
    return this.enabled(a) && this.enabled(b) && this.billing.wallet.admits(a) === this.billing.wallet.admits(b);
  }
  private gate(actor: CallActor) {
    if (!this.enabled(actor.userId))
      throw new ApiError("CALL_FEATURE_UNAVAILABLE", 403);
  }
  async create(
    actor: CallActor,
    hostId: string,
    key: string,
    mode: "voice" | "video" = "voice",
  ) {
    this.gate(actor);
    if (!this.pairEnabled(actor.userId, hostId))
      throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
    return this.snapshot(
      await this.calls.create(actor, hostId, key, mode),
      actor,
    );
  }
  async cancelOutbound(actor: CallActor, id: string) {
    const call = await this.calls.cancelOutbound(actor, id);
    if (call.state === "ENDED") await this.cleanup(call);
  }

  async active(actor: CallActor) {
    if (!this.enabled(actor.userId)) return { enabled: false, call: null };
    const call = await this.calls.active(actor);
    return {
      enabled: true,
      call: call ? (await this.get(actor, call.id)).call : null,
    };
  }
  async get(actor: CallActor, id: string) {
    // Existing participants may recover a terminal state while admission is disabled.
    const original = await this.calls.find(id);
    this.calls.authorize(original, actor);
    const call = await this.synchronize(original);
    return this.snapshot(call, actor);
  }
  async peerPhoto(actor: CallActor, id: string) {
    const photo = await this.calls.peerPhoto(actor, id);
    return this.storage.read(photo.key, photo.publicObject);
  }
  async action(
    actor: CallActor,
    id: string,
    action: "accept" | "decline" | "end",
    reason: string,
  ) {
    if (action === "accept") {
      this.gate(actor);
      const original = await this.calls.find(id);
      this.calls.authorize(original, actor);
      if (!this.enabled(original.caller_id) || !this.enabled(original.host_id))
        throw new ApiError("CALL_FEATURE_UNAVAILABLE", 403);
    }
    let call = await this.calls.action(actor, id, action, reason);
    if (action === "accept") call = await this.prepare(call);
    if (call.state === "ENDED") await this.cleanup(call);
    return this.snapshot(call, actor);
  }
  private async prepare(call: CallRecord) {
    if (call.state === "CONNECTING" && !call.room_ready) {
      const id = call.id;
      const lease = await this.calls.claimPreparation(id);
      if (lease) {
        try {
          // One leased attempt performs provider I/O outside database locks. A concurrent end wins.
          await this.rtc.prepare(call.room_name);
          call = await this.calls.ready(id, lease);
        } catch {
          call = await this.calls.preparationFailed(id, lease);
        }
      } else {
        call = (await this.calls.find(id))!;
      }
    }
    return call;
  }
  private async upgradeSnapshot(
    request: VideoRequestRecord | undefined,
    now: Date,
  ) {
    if (!request) return null;
    return {
      id: request.id,
      status: request.status,
      video_rate_per_minute: null,
      host_net_per_minute: null,
      expires_in_s: Math.max(
        0,
        // PostgreSQL timestamptz(3) can round the expiry up by a millisecond.
        Math.min(15, Math.ceil((request.expires_at.getTime() - now.getTime()) / 1000)),
      ),
      expires_at: request.expires_at.toISOString(),
      requests_left: Math.max(
        0,
        3 - (await this.calls.videoRequestCount(request.call_id)),
      ),
    };
  }
  async requestVideo(actor: CallActor, id: string, key: string) {
    this.gate(actor);
    const call = await this.calls.find(id);
    this.calls.authorize(call, actor);
    if (!this.enabled(call.host_id))
      throw new ApiError("CALL_HOST_UNAVAILABLE", 409);
    const request = await this.calls.requestVideo(actor, id, key);
    return {
      upgrade: await this.upgradeSnapshot(request, await this.calls.clock()),
    };
  }
  async answerVideo(
    actor: CallActor,
    id: string,
    requestId: string,
    action: "accept" | "decline" | "cancel",
  ) {
    if (action === "accept") {
      this.gate(actor);
      const original = await this.calls.find(id);
      this.calls.authorize(original, actor);
      if (!this.enabled(original.caller_id) || !this.enabled(original.host_id))
        throw new ApiError("CALL_FEATURE_UNAVAILABLE", 403);
    }
    const call = await this.calls.answerVideo(actor, id, requestId, action);
    return this.snapshot(call, actor, action === "accept");
  }
  private async videoPermissions(call: CallRecord, strict = false) {
    if (
      call.mode !== "video" ||
      call.video_grants_ready ||
      !call.room_ready ||
      call.state === "ENDED"
    )
      return call;
    // Direct-video JWTs already carry camera publishing permission, including for
    // participants that have not joined yet. Only existing voice peers need an RPC.
    if (call.initial_mode === "video") return this.calls.videoGranted(call.id);
    try {
      const complete = await this.rtc.enableVideo(call.room_name, [
        call.caller_id,
        call.host_id,
      ]);
      if (!complete) return (await this.calls.find(call.id))!;
    } catch {
      if (strict) throw new ApiError("CALL_VIDEO_UNAVAILABLE", 503, null, 2);
      // Passive recovery must still deliver authoritative state and fresh scoped
      // credentials while provider permission synchronization is retried.
      return (await this.calls.find(call.id))!;
    }
    // End may win during provider I/O. Never return a live snapshot after it.
    return this.calls.videoGranted(call.id);
  }
  private async snapshot(
    call: CallRecord,
    actor: CallActor,
    strictVideo = false,
  ) {
    this.calls.authorize(call, actor);
    call = await this.calls.enforceBlocks(call.id);
    call = await this.videoPermissions(call, strictVideo);
    const now = await this.calls.clock();
    const host = actor.userId === call.host_id;
    const matching = host ? null : await this.calls.quickMatch(call);
    let credentials =
      call.room_ready &&
      (call.state === "CONNECTING" || call.state === "ACTIVE")
        ? await this.rtc.credentials(
            call.room_name,
            actor.userId,
            call.mode === "video",
          )
        : null;
    // A block can commit while provider signing or permission synchronization awaits.
    // Re-read the durable decision before returning any media credentials.
    call = await this.calls.enforceBlocks(call.id);
    if (call.state === "ENDED") {
      credentials = null;
      if (call.cleanup_pending) await this.cleanup(call);
    }
    const billing=await this.billing.summary(call);
    return {
      call: {
        id: call.id,
        quick_match_attempt_id: matching?.attempt_id ?? null,
        match_result: matching?.match_result ?? null,
        mode: call.mode,
        can_request_video:
          call.state === "ACTIVE" &&
          call.mode === "voice" &&
          (await this.calls.videoAllowed(call)),
        upgrade: await this.upgradeSnapshot(
          await this.calls.latestVideo(call.id),
          now,
        ),
        status: call.state,
        version: call.version,
        role: host ? "HOST" : "USER",
        billing_mode: call.billing_mode,
        billing:billing&&host?{...billing,balance_subunits:undefined,reserved_subunits:undefined,spendable_subunits:undefined,legacy_balance_subunits:undefined,new_balance_subunits:undefined,revision:undefined,frozen:undefined,seconds_left:undefined}:billing,
        peer: await this.calls.peer(
          host ? call.caller_id : call.host_id,
          call.id,
        ),
        rate_per_minute: billing?.rate_per_minute??null,
        video_rate_per_minute: billing?.video_rate_per_minute??null,
        ring_timeout_s: 30,
        ring_expires_at: call.ring_expires_at.toISOString(),
        connect_expires_at: call.connect_expires_at?.toISOString() ?? null,
        started_at: call.connected_at?.toISOString() ?? null,
        ended_at: call.ended_at?.toISOString() ?? null,
        end_reason: call.end_reason,
        duration_seconds: call.connected_at
          ? Math.max(
              0,
              Math.floor(
                ((call.ended_at?.getTime() ?? now.getTime()) -
                  call.connected_at.getTime()) /
                  1000,
              ),
            )
          : 0,
        server_time: now.toISOString(),
        rtc: credentials
          ? { ...credentials, identity: actor.userId, room: call.room_name }
          : null,
      },
    };
  }
  async synchronize(original: CallRecord) {
    if (original.state === "ENDED") return original;
    original = await this.calls.enforceBlocks(original.id);
    if (original.state === "ENDED") {
      await this.cleanup(original);
      return original;
    }
    let ready: boolean | undefined;
    if (!this.enabled(original.caller_id) || !this.enabled(original.host_id)) {
      const ended = await this.calls.terminate(original.id, "UNAVAILABLE");
      await this.cleanup(ended);
      return ended;
    }
    const prepared = await this.prepare(original);
    if (
      prepared.room_ready &&
      (prepared.state === "CONNECTING" || prepared.state === "ACTIVE")
    ) {
      try {
        const peers = await this.rtc.participants(prepared.room_name);
        ready = [prepared.caller_id, prepared.host_id].every((id) =>
          peers.some((p) => p.identity === id && p.audio &&
            (prepared.billing_mode !== 'PAID_TEST' || prepared.mode !== 'video' || p.video === true)),
        );
      } catch {
        ready = undefined;
      }
    }
    const call = await this.calls.reconcile(prepared, ready);
    if (call.state === "ENDED") await this.cleanup(call);
    return call;
  }
  async mediaState(actor:CallActor,id:string,ready:boolean,video:boolean){
    await this.calls.mediaState(actor,id,ready,video);return this.get(actor,id);
  }
  async summary(actor:CallActor,id:string){
    const snap=await this.get(actor,id);const call=snap.call;
    if(call.status!=='ENDED')throw new ApiError('CALL_NOT_ENDED',409);
    return {summary:{call_id:id,role:call.role,counterpart:{id:call.peer.id,name:call.peer.name,photo_url:call.peer.photo_url},
      duration_seconds:call.billing?.billable_seconds??call.duration_seconds,diamonds_spent:call.billing?.charged_subunits??0,
      rateable:await this.ratings.eligible(actor.userId,id),billing_mode:call.billing_mode,kind:call.mode,end_reason:call.end_reason,
      subunits_per_diamond:call.billing?.subunits_per_diamond??1,earnings_paise:call.billing?.host_earned_paise??0}};
  }
  private async cleanup(call: CallRecord) {
    try {
      await this.rtc.close(call.room_name);
      await this.calls.cleanupSucceeded(call.id);
    } catch {
      await this.calls.cleanupFailed(call.id);
      this.logger.warn({ code: "CALL_ROOM_CLEANUP_RETRY", call_id: call.id });
    }
  }
  async sweep() {
    const claimed = await this.calls.claim();
    await Promise.all(
      claimed.map(async (call) => {
        try {
          if (call.state === "ENDED") await this.cleanup(call);
          else await this.videoPermissions(await this.synchronize(call));
        } catch {
          this.logger.warn({ code: "CALL_RECONCILE_RETRY", call_id: call.id });
        } finally {
          await this.calls.release(call.id, call.lease_id);
        }
      }),
    );
  }
}
