package `in`.dilki.mobile

import java.util.UUID

/** Parse before presenting any UI. A push remains a hint, never media authorization. */
internal data class CallPushEnvelope(val id: String, val session: String, val event: String, val expires: Long, val video: Boolean, val name: String) {
    companion object {
        private fun uuid(value: String?): Boolean = value != null && runCatching { UUID.fromString(value).toString() == value }.getOrDefault(false)
        fun parse(data: Map<String, String>, session: String?, now: Long, elapsed: Long = now, serverNow: Long? = null): CallPushEnvelope? {
            val id = data["call_id"]
            val recipient = data["recipient_session_id"]
            val event = data["event"]
            val expires = data["expires_at_ms"]?.toLongOrNull() ?: return null
            if (data["schema"] != "1" || !uuid(id) || !uuid(recipient) || recipient != session || event !in setOf("incoming", "cancel")) return null
            // FCM bounds transport lifetime. Anchor the remaining sender TTL to device
            // elapsed time, never to its potentially skewed/adjusted wall clock.
            val sent = data["sent_at_ms"]?.toLongOrNull()
            if (data.containsKey("sent_at_ms") && sent == null) return null
            val lifetime = runCatching { Math.subtractExact(expires, sent ?: (serverNow ?: now)) }.getOrNull() ?: return null
            if (event == "incoming" && (lifetime <= 0 || lifetime > 40_000)) return null
            val remaining = runCatching { Math.subtractExact(expires, serverNow ?: now) }.getOrNull() ?: return null
            if (event == "incoming" && (remaining <= 0 || remaining > 40_000)) return null
            if (data["mode"] !in setOf("voice", "video")) return null
            return CallPushEnvelope(id!!, recipient!!, event!!, elapsed + remaining.coerceIn(0, 30_000), data["mode"] == "video", data["caller_name"].orEmpty().take(80))
        }
    }
}
