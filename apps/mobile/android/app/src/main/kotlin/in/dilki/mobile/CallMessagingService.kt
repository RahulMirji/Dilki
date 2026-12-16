package `in`.dilki.mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.widget.RemoteViews
import com.google.firebase.FirebaseApp
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.util.UUID

class CallMessagingService : FirebaseMessagingService() {
    override fun onNewToken(token: String) { CallPushRuntime.tokenChanged() }
    override fun onMessageReceived(message: RemoteMessage) {
        if (message.data["event"] == "chat") ChatPushRuntime.receive(this, message.data)
        else CallPushRuntime.receive(this, message.data)
    }
}

/** Native notification delivery works without starting Flutter or a microphone. */
internal object CallPushRuntime {
    private const val CHANNEL = "dilki_incoming_calls_v1"
    private var channel: MethodChannel? = null
    private var ownerEngine: FlutterEngine? = null
    private val presentation = IncomingCallAlertPolicy()
    private val main = Handler(Looper.getMainLooper())
    private fun prefs(context: Context) = context.getSharedPreferences("dilki_call_push", Context.MODE_PRIVATE)
    private fun manager(context: Context) = context.getSystemService(NotificationManager::class.java)
    @Suppress("DEPRECATION")
    private fun enabled(context: Context): Boolean = context.packageName == "in.dilki.mobile.dev" &&
        context.packageManager.getApplicationInfo(context.packageName, PackageManager.GET_META_DATA)
            .metaData?.getBoolean("in.dilki.mobile.CALL_PUSH_ENABLED", false) == true

    fun attach(context: Context, engine: FlutterEngine) {
        if (ownerEngine === engine) return
        ownerEngine = engine
        channel?.setMethodCallHandler(null)
        channel = MethodChannel(engine.dartExecutor.binaryMessenger, "in.dilki.mobile/call_push").also { bridge ->
            bridge.setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "token" -> {
                            if (!enabled(context) || FirebaseApp.initializeApp(context) == null) {
                                result.success(null)
                            } else {
                                val messaging = FirebaseMessaging.getInstance()
                                messaging.isAutoInitEnabled = true
                                messaging.token.addOnCompleteListener { task ->
                                    if (task.isSuccessful) result.success(task.result) else result.error("FCM_UNAVAILABLE", "Token unavailable", null)
                                }
                            }
                        }
                        "configure" -> {
                            configure(context, call.argument<String>("sessionId"), call.argument<Map<String, String>>("labels").orEmpty())
                            result.success(null)
                        }
                        "clock" -> {
                            val server = call.argument<Number>("serverTimeMs")?.toLong()
                            val age = call.argument<Number>("ageMs")?.toLong()
                            if (server != null && server > 0 && age != null && age in 0..60_000 &&
                                server <= Long.MAX_VALUE - age) {
                                prefs(context).edit().putLong("clockServer", server + age)
                                    .putLong("clockElapsed", SystemClock.elapsedRealtime())
                                    .putInt("clockBoot", boot(context)).commit()
                            }
                            result.success(null)
                        }
                        "takeAction" -> {
                            val stored = prefs(context).getString("pending", null)
                            val value = stored?.let { JSONObject(it) }
                            val remaining = (value?.optLong("expires", 0) ?: 0) - SystemClock.elapsedRealtime()
                            if (value == null || value.optInt("boot", -1) != boot(context) || remaining !in 1..30_000 ||
                                value.optString("sessionId") != prefs(context).getString("session", null)) {
                                prefs(context).edit().remove("pending").commit()
                                result.success(null)
                            } else result.success(value.keys().asSequence().associateWith { value.get(it) } + ("remainingMs" to remaining))
                        }
                        "takeChatAction" -> result.success(ChatPushRuntime.takeAction(context))
                        "ackChatAction" -> {
                            ChatPushRuntime.acknowledge(context, call.argument<String>("deliveryId"))
                            result.success(null)
                        }
                        "session" -> result.success(prefs(context).getString("session", null))
                        "ackAction" -> {
                            val stored = prefs(context).getString("pending", null)?.let { JSONObject(it) }
                            if (stored?.optString("deliveryId") == call.argument<String>("deliveryId")) {
                                prefs(context).edit().remove("pending").commit()
                            }
                            result.success(null)
                        }
                        "dismiss" -> {
                            call.argument<String>("callId")?.let { dismiss(context, it) }
                            result.success(null)
                        }
                        "incomingScreen" -> {
                            val id = call.argument<String>("callId")
                            if (id != null) incomingScreen(context, id, call.argument<Boolean>("visible") == true)
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (_: Exception) {
                    result.error("CALL_PUSH_UNAVAILABLE", "Call notifications unavailable", null)
                }
            }
        }
        engine.addEngineLifecycleListener(object : FlutterEngine.EngineLifecycleListener {
            override fun onPreEngineRestart() {}
            override fun onEngineWillDestroy() {
                if (ownerEngine === engine) {
                    channel?.setMethodCallHandler(null); channel = null; ownerEngine = null
                    visibility(context, false)
                }
            }
        })
    }

    @Synchronized private fun configure(context: Context, session: String?, labels: Map<String, String>) {
        ChatPushRuntime.configure(context, session, labels)
        val store = prefs(context)
        if (store.getString("session", null) != session) {
            clearNotifications(context)
            presentation.clear()
            store.edit().clear().commit()
        }
        store.edit().putString("session", session).apply {
            labels.forEach { (key, value) -> putString(key, value.take(120)) }
        }.commit()
        if (session == null && FirebaseApp.getApps(context).isNotEmpty()) FirebaseMessaging.getInstance().isAutoInitEnabled = false
        if (Build.VERSION.SDK_INT >= 26 && session != null) {
            manager(context).createNotificationChannel(NotificationChannel(CHANNEL, labels["channel"].orEmpty(), NotificationManager.IMPORTANCE_HIGH).apply {
                setSound(null, null)
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 400, 200, 400)
                lockscreenVisibility = Notification.VISIBILITY_PRIVATE
            })
        }
    }

    fun tokenChanged() { main.post { channel?.invokeMethod("changed", null) } }

    @Synchronized fun visibility(context: Context, value: Boolean) {
        presentation.resumed = value
        val invite = presentation.invitation ?: return
        if (presentation.notification(SystemClock.elapsedRealtime()) == null) manager(context).cancel(invite.id, 0)
        else showNotification(context, invite)
    }

    @Synchronized private fun incomingScreen(context: Context, id: String, visible: Boolean) {
        if (visible) {
            presentation.screenId = id
            if (presentation.resumed) manager(context).cancel(id, 0)
        } else if (presentation.screenId == id) {
            presentation.screenId = null
            dismiss(context, id)
        }
    }

    @Synchronized fun receive(context: Context, data: Map<String, String>) {
        if (!enabled(context)) return
        val store = prefs(context)
        val now = System.currentTimeMillis()
        val elapsed = SystemClock.elapsedRealtime()
        val anchor = store.getLong("clockElapsed", -1)
        val server = store.getLong("clockServer", -1)
        val age = elapsed - anchor
        val serverNow = if (store.getInt("clockBoot", -1) == boot(context) && server > 0 &&
            anchor >= 0 && age in 0..2_700_000 && server <= Long.MAX_VALUE - age) server + age else null
        val invite = CallPushEnvelope.parse(data, store.getString("session", null), now, elapsed, serverNow) ?: return
        val key = "seen:${invite.id}"
        // Bound persisted tombstones, retaining them beyond FCM's short TTL.
        store.all.filter { it.key.startsWith("seen:") && (it.value as? Long ?: 0) < now }.keys.forEach {
            store.edit().remove(it).remove("nonce:${it.removePrefix("seen:")}").apply()
        }
        if (invite.event == "cancel") { dismiss(context, invite.id); return }
        if (store.contains(key)) return
        store.edit().putLong(key, now + 120_000).commit()
        if (!manager(context).areNotificationsEnabled()) return
        // Keep the invite/nonce during the full page. Locking the phone restores the
        // native alert for the remaining deadline; leaving the page retires it.
        presentation.invitation = invite
        pending(context, invite, "open")
        if (presentation.notification(elapsed) != null) showNotification(context, invite)
        // API 24/25 lacks timeoutAfter. A private alarm is unnecessary: this bounded process
        // timer is best effort; stale taps still require server validation.
        main.postDelayed({ dismiss(context, invite.id) }, (invite.expires - elapsed).coerceIn(1, 30_000))
    }

    private fun showNotification(context: Context, invite: CallPushEnvelope) {
        val store = prefs(context)
        val now = SystemClock.elapsedRealtime()
        if (invite.expires <= now || invite.session != store.getString("session", null) ||
            !store.contains("nonce:${invite.id}") || !manager(context).areNotificationsEnabled()) return
        val text = store.getString(if (invite.video) "video" else "voice", "Incoming call") ?: "Incoming call"
        val decline = pending(context, invite, "decline")
        val answer = pending(context, invite, "answer")
        val avatar = initialAvatar(invite.name)
        val headsUp = incomingCallHeadsUp(context, invite, text, avatar, decline, answer)
        fun build(customHeadsUp: Boolean): Notification {
            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
            @Suppress("DEPRECATION")
            return builder.setSmallIcon(R.drawable.ic_call_notification)
                .setContentTitle(invite.name).setContentText(text)
                .setColor(0xFF5B7CFA.toInt()).setLargeIcon(avatar)
                .setCategory(Notification.CATEGORY_CALL).setVisibility(Notification.VISIBILITY_PRIVATE)
                .setPriority(Notification.PRIORITY_HIGH).setOnlyAlertOnce(true).setAutoCancel(true)
                .setVibrate(longArrayOf(0, 400, 200, 400))
                .setContentIntent(pending(context, invite, "open"))
                .apply {
                    addAction(Notification.Action.Builder(null, store.getString("decline", ""), decline).build())
                    addAction(Notification.Action.Builder(null, store.getString("answer", ""), answer).build())
                    if (canUseFullScreenIntent(context)) setFullScreenIntent(pending(context, invite, "open"), true)
                    if (Build.VERSION.SDK_INT >= 24 && customHeadsUp) setCustomHeadsUpContentView(headsUp)
                    if (Build.VERSION.SDK_INT >= 26) setTimeoutAfter((invite.expires - now).coerceIn(1, 30_000))
                }
                .build()
        }
        try {
            manager(context).notify(invite.id, 0, build(customHeadsUp = true))
        } catch (_: SecurityException) {
            // The user can revoke notification access while a call is ringing.
        } catch (_: IllegalArgumentException) {
            // Fall back to the platform template if an OEM rejects our RemoteViews.
            try {
                manager(context).notify(invite.id, 0, build(customHeadsUp = false))
            } catch (_: SecurityException) {
            } catch (_: IllegalArgumentException) {
            }
        }
    }

    private fun canUseFullScreenIntent(context: Context): Boolean = when {
        Build.VERSION.SDK_INT >= 34 -> manager(context).canUseFullScreenIntent()
        Build.VERSION.SDK_INT >= 29 -> context.checkSelfPermission(Manifest.permission.USE_FULL_SCREEN_INTENT) ==
            PackageManager.PERMISSION_GRANTED
        else -> true
    }

    private fun incomingCallHeadsUp(
        context: Context,
        invite: CallPushEnvelope,
        subtitle: String,
        avatar: Bitmap,
        decline: PendingIntent,
        answer: PendingIntent,
    ) = RemoteViews(context.packageName, R.layout.notification_incoming_call_heads_up).apply {
        val store = prefs(context)
        setTextViewText(R.id.call_popup_brand, context.getString(R.string.app_name))
        setTextViewText(R.id.call_popup_name, invite.name.ifBlank { "Dilki" })
        setTextViewText(R.id.call_popup_subtitle, subtitle)
        setTextViewText(R.id.call_popup_decline, store.getString("decline", "Decline") ?: "Decline")
        setTextViewText(R.id.call_popup_answer, store.getString("answer", "Answer") ?: "Answer")
        setImageViewBitmap(R.id.call_popup_avatar, avatar)
        setContentDescription(R.id.call_popup_avatar, invite.name.ifBlank { "Dilki" })
        setOnClickPendingIntent(R.id.call_popup_decline, decline)
        setOnClickPendingIntent(R.id.call_popup_answer, answer)
    }

    private fun initialAvatar(name: String): Bitmap {
        val bitmap = Bitmap.createBitmap(96, 96, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = 0xFFEAF0FF.toInt() }
        canvas.drawCircle(48f, 48f, 48f, paint)
        paint.color = 0xFF5B7CFA.toInt()
        paint.textSize = 42f
        paint.typeface = Typeface.create("sans-serif", Typeface.BOLD)
        paint.textAlign = Paint.Align.CENTER
        val trimmed = name.trim()
        val initial = if (trimmed.isEmpty()) "D" else String(Character.toChars(trimmed.codePointAt(0)))
        canvas.drawText(initial, 48f, 48f - (paint.ascent() + paint.descent()) / 2, paint)
        return bitmap
    }

    private fun pending(context: Context, invite: CallPushEnvelope, action: String): PendingIntent {
        val store = prefs(context)
        val key = "nonce:${invite.id}"
        val nonce = store.getString(key, null) ?: UUID.randomUUID().toString().also { store.edit().putString(key, it).commit() }
        val intent = Intent(context, MainActivity::class.java)
            .setData(Uri.Builder().scheme("dilki-call-push").authority("invite").appendPath(invite.id).appendPath(action).build())
            .putExtra("pushCall", invite.id).putExtra("pushSession", invite.session).putExtra("pushAction", action)
            .putExtra("pushExpires", invite.expires)
            .putExtra("pushBoot", boot(context)).putExtra("pushName", invite.name).putExtra("pushVideo", invite.video)
            .putExtra("pushNonce", nonce)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    @Synchronized fun action(context: Context, intent: Intent?) {
        if (ChatPushRuntime.action(context, intent)) {
            main.post { channel?.invokeMethod("action", null) }
            return
        }
        val action = intent?.getStringExtra("pushAction") ?: return
        intent.removeExtra("pushAction")
        if (action !in setOf("open", "answer", "decline")) return
        val id = intent.getStringExtra("pushCall") ?: return
        val session = intent.getStringExtra("pushSession") ?: return
        val store = prefs(context)
        if (!enabled(context) || store.getString("session", null) != session ||
            store.getString("nonce:$id", null) == null || store.getString("nonce:$id", null) != intent.getStringExtra("pushNonce")) return
        val expires = intent.getLongExtra("pushExpires", 0)
        if (intent.getIntExtra("pushBoot", -1) != boot(context) || expires - SystemClock.elapsedRealtime() !in 1..30_000) { dismiss(context, id); return }
        prefs(context).edit().putString("pending", JSONObject(mapOf("callId" to id, "sessionId" to session, "action" to action,
            "expires" to expires, "boot" to boot(context), "deliveryId" to UUID.randomUUID().toString())).toString()).commit()
        presentation.action(action, CallPushEnvelope(id, session, "incoming", expires,
            intent.getBooleanExtra("pushVideo", false), intent.getStringExtra("pushName").orEmpty().take(80)))
        if (action == "decline") dismiss(context, id)
        else {
            // Opening/answering is not a terminal decision until authenticated API work
            // succeeds. Rebuild the hint after a cold start so re-lock can restore it.
            manager(context).cancel(id, 0)
        }
        main.post { channel?.invokeMethod("action", null) }
    }
    private fun boot(context: Context) = Settings.Global.getInt(context.contentResolver, Settings.Global.BOOT_COUNT, 0)
    @Synchronized fun dismiss(context: Context, id: String) {
        presentation.dismiss(id)
        manager(context).cancel(id, 0)
        prefs(context).edit().remove("nonce:$id").putLong("seen:$id", System.currentTimeMillis() + 120_000).apply()
    }
    private fun clearNotifications(context: Context) {
        manager(context).activeNotifications.filter { it.tag?.matches(Regex("[0-9a-f-]{36}")) == true }.forEach { manager(context).cancel(it.tag, it.id) }
    }
}
