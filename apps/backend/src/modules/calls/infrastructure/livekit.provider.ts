import { Inject, Injectable } from "@nestjs/common";
import {
  AccessToken,
  RoomServiceClient,
  TrackSource,
} from "livekit-server-sdk";
import { CallRtc } from "../application/ports.js";
import { CallConfig } from "./call-config.js";

@Injectable()
export class LivekitProvider extends CallRtc {
  private readonly rooms?: RoomServiceClient;
  constructor(@Inject(CallConfig) private readonly config: CallConfig) {
    super();
    const rtc = config.rtc;
    if (rtc)
      this.rooms = new RoomServiceClient(
        rtc.apiUrl,
        rtc.apiKey,
        rtc.apiSecret,
        {
          requestTimeout: 2,
        },
      );
  }
  async prepare(room: string) {
    await this.rooms!.createRoom({
      name: room,
      maxParticipants: 2,
      emptyTimeout: 30,
      departureTimeout: 10,
    });
  }
  async participants(room: string) {
    try {
      return (await this.rooms!.listParticipants(room)).map((p) => ({
        identity: p.identity,
        audio: p.tracks.some(
          (t) => t.type === 0 && t.source === TrackSource.MICROPHONE,
        ),
        video: p.tracks.some(
          (t) => t.type === 1 && t.source === TrackSource.CAMERA,
        ),
      }));
    } catch (error) {
      if ((error as { code?: string }).code === "not_found") return [];
      throw error;
    }
  }
  async close(room: string) {
    try {
      await this.rooms!.deleteRoom(room);
    } catch (error) {
      if ((error as { code?: string }).code !== "not_found") throw error;
    }
  }
  async enableVideo(room: string, identities: string[]) {
    const present = await this.rooms!.listParticipants(room);
    await Promise.all(
      present
        .filter((p) => identities.includes(p.identity))
        .map((p) =>
          this.rooms!.updateParticipant(room, p.identity, {
            permission: {
              canSubscribe: true,
              canPublish: true,
              canPublishSources: [TrackSource.MICROPHONE, TrackSource.CAMERA],
              canPublishData: false,
              canUpdateMetadata: false,
            },
          }),
        ),
    );
    return identities.every((id) => present.some((p) => p.identity === id));
  }
  async credentials(room: string, identity: string, video = false) {
    const rtc = this.config.rtc!;
    const token = new AccessToken(rtc.apiKey, rtc.apiSecret, {
      identity,
      ttl: 30,
    });
    token.addGrant({
      roomJoin: true,
      room,
      canSubscribe: true,
      canPublish: true,
      canPublishSources: video
        ? [TrackSource.MICROPHONE, TrackSource.CAMERA]
        : [TrackSource.MICROPHONE],
      canPublishData: false,
    });
    return { url: rtc.publicUrl, token: await token.toJwt() };
  }
}
