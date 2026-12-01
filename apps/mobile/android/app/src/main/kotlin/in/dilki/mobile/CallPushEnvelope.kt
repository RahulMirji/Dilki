package `in`.dilki.mobile

import java.util.UUID

/** Parse before presenting any UI. A push remains a hint, never media authorization. */
internal data class CallPushEnvelope(val id: String, val session: String, val event: String, val expires: Long, val video: Boolean, val name: String) {
    companion object {
        private fun uuid(value: String?): Boolean = value != null && runCatching { UUID.fromString(value).toString() == value }.getOrDefault(false)
        fun parse(data: Map<String, String>, session: String?, now: Long): CallPushEnvelope? {
            val id = data["call_id"]
            val recipient = data["recipient_session_id"]
            val event = data["event"]
            val expires = data["expires_at_ms"]?.toLongOrNull() ?: return null
            if (data["schema"] != "1" || !uuid(id) || !uuid(recipient) || recipient != session || event !in setOf("incoming", "cancel")) return null
            if (event == "incoming" && (expires <= now || expires - now > 40_000)) return null
            if (data["mode"] !in setOf("voice", "video")) return null
            return CallPushEnvelope(id!!, recipient!!, event!!, expires, data["mode"] == "video", data["caller_name"].orEmpty().take(80))
        }
    }
}
