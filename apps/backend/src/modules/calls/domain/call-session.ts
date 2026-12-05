export interface CallRecord {
  billing_mode: 'NON_BILLABLE'|'PAID_TEST';
  id: string;
  caller_id: string;
  host_id: string;
  caller_session_id: string;
  host_session_id: string;
  host_availability_version: string | null;
  interaction_version: string | null;
  caller_device_id: string;
  host_device_id: string;
  idempotency_key: string;
  state: "RINGING" | "CONNECTING" | "ACTIVE" | "ENDED";
  mode: "voice" | "video";
  initial_mode: "voice" | "video";
  video_grants_ready: boolean;
  version: number;
  room_name: string;
  room_ready: boolean;
  prepare_lease_id: string | null;
  prepare_lease_until: Date | null;
  created_at: Date;
  ring_expires_at: Date;
  connect_expires_at: Date | null;
  connected_at: Date | null;
  disconnected_at: Date | null;
  ended_at: Date | null;
  end_reason: string | null;
  cleanup_until: Date | null;
  cleanup_pending: boolean;
}
export interface VideoRequestRecord {
  id: string;
  call_id: string;
  request_key: string;
  status: "PENDING" | "ACCEPTED" | "DECLINED" | "TIMEOUT" | "CANCELLED";
  created_at: Date;
  expires_at: Date;
  resolved_at: Date | null;
}
export interface CallActor {
  pricingVersion?:string;
  userId: string;
  sessionId: string;
  deviceId: string;
}
