package `in`.dilki.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.provider.Settings
import org.json.JSONObject
import java.util.UUID

/** Private, session-bound chat hints. Only authenticated REST reads establish message access. */
internal object ChatPushRuntime {
    private const val CHANNEL = "dilki_chat_v1"
    private const val TAG = "dilki-chat:"
    private const val MAX_THREADS = 100
    private val uuid = Regex("[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}")

    private fun prefs(context: Context) = context.getSharedPreferences("dilki_chat_push", Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)
    private fun json(value: String?) = try { value?.let { JSONObject(it) } } catch (_: Exception) { null }

    @Suppress("DEPRECATION")
    private fun enabled(context: Context): Boolean = context.packageName == "in.dilki.mobile.dev" &&
        context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
            .metaData?.getBoolean("in.dilki.mobile.CALL_PUSH_ENABLED", false) == true

    private fun boot(context: Context): Int = Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, -1)

    private fun current(context: Context, value: JSONObject, now: Long): Boolean =
        value.optInt("boot", -2) == boot(context) &&
            ChatPushTiming.active(value.optLong("received", -1), value.optLong("expires", -1), now)

    @Synchronized fun configure(context: Context, session: String?, labels: Map<String, String>) {
        val store = prefs(context)
        val validSession = session?.takeIf { uuid.matches(it) }
        if (store.getString("session", null) != validSession || validSession == null) {
            manager(context).activeNotifications.filter { it.tag?.startsWith(TAG) == true }.forEach {
                manager(context).cancel(it.tag, it.id)
            }
            store.edit().clear().commit()
        }
        store.edit().putString("session", validSession).apply {
            for (key in listOf("chatChannel", "chatMessage", "chatRequest")) {
                labels[key]?.let { putString(key, it.take(160)) }
            }
        }.commit()
        cleanup(context)
        if (Build.VERSION.SDK_INT >= 26 && validSession != null) {
            manager(context).createNotificationChannel(NotificationChannel(
                CHANNEL, labels["chatChannel"].orEmpty().ifBlank { "Messages" }, NotificationManager.IMPORTANCE_DEFAULT,
            ).apply { lockscreenVisibility = Notification.VISIBILITY_PRIVATE })
        }
    }

    /** Persist at most one nonce per thread; expire and bound records without touching call hints. */
    private fun cleanup(context: Context, incoming: String? = null) {
        val store = prefs(context)
        val now = SystemClock.elapsedRealtime()
        val entries = store.all.filterKeys { it.startsWith("thread:") }.mapNotNull { (key, raw) ->
            val value = json(raw as? String)
            if (value == null || value.optString("session") != store.getString("session", null) || !current(context, value, now)) {
                store.edit().remove(key).commit()
                manager(context).cancel(TAG + key.removePrefix("thread:"), 0)
                null
            } else key to value.optLong("updated", 0)
        }.sortedBy { it.second }
        val extra = if (incoming != null && !store.contains("thread:$incoming")) 1 else 0
        entries.take((entries.size + extra - MAX_THREADS).coerceAtLeast(0)).forEach { (key, _) ->
            store.edit().remove(key).commit()
            manager(context).cancel(TAG + key.removePrefix("thread:"), 0)
        }
        val pending = json(store.getString("pending", null))
        if (pending != null && (pending.optString("sessionId") != store.getString("session", null) || !current(context, pending, now))) {
            store.edit().remove("pending").commit()
        }
    }

    @Synchronized fun receive(context: Context, data: Map<String, String>) {
        if (!enabled(context) || data["schema"] != "1" || data["event"] != "chat") return
        val chat = data["chat_id"]?.takeIf { uuid.matches(it) }?.lowercase() ?: return
        val session = data["recipient_session_id"]?.takeIf { uuid.matches(it) } ?: return
        val kind = data["kind"]?.takeIf { it == "chat_messages" || it == "chat_requests" } ?: return
        val sent = data["sent_at_ms"]?.toLongOrNull() ?: return
        val now = SystemClock.elapsedRealtime()
        val expires = ChatPushTiming.expires(sent, now) ?: return
        val store = prefs(context)
        if (session != store.getString("session", null) || !manager(context).areNotificationsEnabled()) return
        cleanup(context, chat)
        val previous = json(store.getString("thread:$chat", null))
        // A delayed FCM retry must not replace a newer thread hint.
        if (previous != null && previous.optLong("sent", 0) > sent) return
        val nonce = previous?.optString("nonce")?.takeIf { uuid.matches(it) } ?: UUID.randomUUID().toString()
        val record = JSONObject(mapOf("session" to session, "nonce" to nonce, "expires" to expires, "updated" to now, "sent" to sent, "received" to now, "boot" to boot(context)))
        if (!store.edit().putString("thread:$chat", record.toString()).commit()) return
        val intent = Intent(context, MainActivity::class.java)
            .setData(Uri.Builder().scheme("dilki-chat-push").authority("thread").appendPath(session).appendPath(chat).build())
            .putExtra("pushChatId", chat).putExtra("pushChatSession", session).putExtra("pushChatNonce", nonce)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        val tap = PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val text = store.getString(if (kind == "chat_requests") "chatRequest" else "chatMessage", null)
            ?.takeIf { it.isNotBlank() } ?: if (kind == "chat_requests") "New message request" else "New message"
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        @Suppress("DEPRECATION")
        val notification = builder.setSmallIcon(android.R.drawable.ic_dialog_email)
            .setContentTitle(context.getString(R.string.app_name)).setContentText(text)
            .setCategory(Notification.CATEGORY_MESSAGE).setVisibility(Notification.VISIBILITY_PRIVATE)
            .setPriority(Notification.PRIORITY_DEFAULT).setOnlyAlertOnce(true).setAutoCancel(true)
            .setContentIntent(tap)
            .apply { if (Build.VERSION.SDK_INT >= 26) setTimeoutAfter((expires - now).coerceAtLeast(1)) }
            .build()
        try { manager(context).notify(TAG + chat, 0, notification) } catch (_: SecurityException) {
            // OS permission may be revoked between the permission read and publication.
        } catch (_: IllegalArgumentException) {
            // Invalid OEM notification state must not affect call handling or message storage.
        }
    }

    /** Consumes only a nonce issued by this app to this session's immutable PendingIntent. */
    @Synchronized fun action(context: Context, intent: Intent?): Boolean {
        val chat = intent?.getStringExtra("pushChatId") ?: return false
        intent.removeExtra("pushChatId")
        if (!enabled(context) || !uuid.matches(chat)) return false
        val session = intent.getStringExtra("pushChatSession") ?: return false
        val nonce = intent.getStringExtra("pushChatNonce") ?: return false
        val store = prefs(context)
        cleanup(context)
        val record = json(store.getString("thread:$chat", null)) ?: return false
        if (session != store.getString("session", null) || record.optString("session") != session || record.optString("nonce") != nonce) return false
        val pending = JSONObject(mapOf("chatId" to chat, "sessionId" to session, "deliveryId" to UUID.randomUUID().toString(),
            "expires" to record.optLong("expires", 0), "received" to record.optLong("received", -1), "boot" to boot(context)))
        if (!store.edit().putString("pending", pending.toString()).remove("thread:$chat").commit()) return false
        manager(context).cancel(TAG + chat, 0)
        return true
    }

    @Synchronized fun takeAction(context: Context): Map<String, String>? {
        cleanup(context)
        val store = prefs(context)
        val value = json(store.getString("pending", null)) ?: return null
        if (!enabled(context) || value.optString("sessionId") != store.getString("session", null) ||
            !uuid.matches(value.optString("chatId")) || !uuid.matches(value.optString("deliveryId"))) {
            store.edit().remove("pending").commit()
            return null
        }
        return mapOf("chatId" to value.getString("chatId"), "sessionId" to value.getString("sessionId"), "deliveryId" to value.getString("deliveryId"))
    }

    @Synchronized fun acknowledge(context: Context, deliveryId: String?) {
        val store = prefs(context)
        val pending = json(store.getString("pending", null)) ?: return
        if (pending.optString("deliveryId") == deliveryId && pending.optString("sessionId") == store.getString("session", null)) {
            store.edit().remove("pending").commit()
        }
    }
}
