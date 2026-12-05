export abstract class CallRtc {
  abstract prepare(room: string): Promise<void>;
  abstract participants(
    room: string,
  ): Promise<Array<{ identity: string; audio: boolean; video?: boolean }>>;
  abstract close(room: string): Promise<void>;
  abstract credentials(
    room: string,
    identity: string,
    video?: boolean,
  ): Promise<{ url: string; token: string }>;
  abstract enableVideo(room: string, identities: string[]): Promise<boolean>;
}
