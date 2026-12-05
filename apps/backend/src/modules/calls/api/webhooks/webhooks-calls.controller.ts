import {Controller,Headers,HttpCode,Inject,Post,Req,type RawBodyRequest} from '@nestjs/common';
import {ApiOperation} from '@nestjs/swagger';
import type {FastifyRequest} from 'fastify';
import {WebhookReceiver} from 'livekit-server-sdk';
import {createHash} from 'node:crypto';
import {Public} from '../../../../platform/auth/public-routes.js';
import {ApiError} from '../../../../platform/http/api-exception.filter.js';
import {Database} from '../../../../platform/database/prisma.service.js';
import {CallConfig} from '../../infrastructure/call-config.js';
import {CallsService} from '../../application/calls.service.js';
import type {CallRecord} from '../../domain/call-session.js';
@Controller('webhooks')
export class CallsWebhooksController {
 constructor(@Inject(CallConfig) private readonly config:CallConfig,@Inject(Database) private readonly db:Database,@Inject(CallsService) private readonly calls:CallsService){}
 @Post('livekit') @Public() @HttpCode(200) @ApiOperation({operationId:'callsLivekitWebhook'})
 async receive(@Req() req:RawBodyRequest<FastifyRequest>,@Headers('authorization') signature:string){
  const raw=req.rawBody??(Buffer.isBuffer(req.body)?req.body:undefined),rtc=this.config.rtc;
  if(!rtc||!raw||typeof signature!=='string')throw new ApiError('RTC_WEBHOOK_UNAVAILABLE',503);
  let event;
  try{event=await new WebhookReceiver(rtc.apiKey,rtc.apiSecret).receive(raw.toString(),signature);}catch{throw new ApiError('RTC_WEBHOOK_SIGNATURE_INVALID',401);}
  if(!event.id||!event.room?.name)return {received:true};
  const payload={event:event.event,room:event.room.name};
  await this.db.$executeRaw`INSERT INTO webhook_events(provider,realm,event_id,payload,payload_hash) VALUES('livekit','TEST',${event.id},${JSON.stringify(payload)}::jsonb,${createHash('sha256').update(raw).digest('hex')}) ON CONFLICT DO NOTHING`;
  const [stored]=await this.db.$queryRaw<{payload_hash:string;processed_at:Date|null}[]>`SELECT payload_hash,processed_at FROM webhook_events WHERE provider='livekit' AND realm='TEST' AND event_id=${event.id}`;
  if(stored!.payload_hash!==createHash('sha256').update(raw).digest('hex'))throw new ApiError('RTC_WEBHOOK_EVENT_CONFLICT',409);
  if(stored!.processed_at)return {received:true};
  const [call]=await this.db.$queryRaw<CallRecord[]>`SELECT * FROM call_sessions WHERE room_name=${event.room.name}`;
  // Re-read current provider state. A late event never resurrects an old room or bills stale time.
  if(call&&call.state!=='ENDED')await this.calls.synchronize(call);
  await this.db.$executeRaw`UPDATE webhook_events SET processed_at=clock_timestamp() WHERE provider='livekit' AND realm='TEST' AND event_id=${event.id}`;
  return {received:true};
 }
}
