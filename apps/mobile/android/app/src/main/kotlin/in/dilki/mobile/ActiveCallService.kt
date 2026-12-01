package `in`.dilki.mobile

import android.Manifest
import android.app.Activity
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.AppOpsManager
import android.app.KeyguardManager
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.Uri
import android.graphics.Rect
import android.graphics.drawable.Icon
import android.util.Rational
import android.util.Log
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.Process
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.lang.ref.WeakReference

/** One retained app engine. The service never creates a second room or isolate. */
internal object ActiveCallRuntime {
    private const val CHANNEL = "dilki_active_call"
    private const val NOTIFICATION_ID = 2401
    private val handler = Handler(Looper.getMainLooper())
    private var engine: FlutterEngine? = null
    private var channel: MethodChannel? = null
    private var activity = WeakReference<Activity>(null)
    private var application: Context? = null
    private var visible = false
    private var call: ActiveCall? = null
    private var startResult: MethodChannel.Result? = null
    private var service: ActiveCallService? = null
    private var draining = false

    val retainedEngine: FlutterEngine? get() = if (call != null || draining) engine else null
    fun retains(candidate: FlutterEngine?) = candidate != null && retainedEngine === candidate

    private data class ActiveCall(
        val id: String,
        val lease: String,
        val peer: String,
        val label: String,
        val mute: String,
        val unmute: String,
        val end: String,
        var muted: Boolean = true,
        val window: CallWindowPolicy = CallWindowPolicy(),
    )

    fun attach(host: Activity, candidate: FlutterEngine) {
        check(engine == null || engine === candidate || call == null) { "Another engine owns the call" }
        activity = WeakReference(host)
        application = host.applicationContext
        if (engine !== candidate || channel == null) {
            channel?.setMethodCallHandler(null)
            engine = candidate
            channel = MethodChannel(candidate.dartExecutor.binaryMessenger, "in.dilki.mobile/calls")
                .also { it.setMethodCallHandler(::handle) }
        }
    }

    fun visibility(host: Activity, value: Boolean) {
        if (activity.get() !== host) return
        visible = value
        call?.window?.resumed = value
        if (value) call?.window?.transitioning = false
        updatePip()
        presentation()
    }

    fun started(host: Activity, value: Boolean) {
        if (activity.get() !== host) return
        call?.window?.started = value
        if (!value) call?.window?.transitioning = false
        updatePip()
        presentation()
    }

    fun pipChanged(host: Activity, inPip: Boolean) {
        if (activity.get() !== host) return
        val current = call ?: return
        current.window.pip = inPip
        current.window.transitioning = false
        current.window.stashed = false
        presentation()
    }

    fun pipUiChanged(host: Activity, stashed: Boolean) {
        if (activity.get() !== host) return
        call?.window?.stashed = stashed
        presentation()
    }

    fun leaveHint(host: Activity) {
        if (activity.get() !== host) return
        val current = call ?: return
        if (!pipAvailable(host) || !current.window.canEnter || service == null) return
        current.window.transitioning = true
        presentation()
        if (Build.VERSION.SDK_INT < 31) enterPip(host)
        handler.postDelayed({
            if (call === current && !current.window.pip) {
                current.window.transitioning = false
                presentation()
            }
        }, 2000)
    }

    fun detach(host: Activity) {
        if (activity.get() !== host) return
        activity.clear()
        visible = false
        call?.window?.apply { resumed = false; started = false; transitioning = false }
        presentation()
        if (call == null && !draining) {
            channel?.setMethodCallHandler(null)
            channel = null
            engine = null
        }
    }

    private fun handle(method: MethodCall, result: MethodChannel.Result) {
        val id = method.argument<String>("callId")
        val lease = method.argument<String>("lease")
        when (method.method) {
            "start" -> {
                if (id.isNullOrBlank() || id.length > 128 || lease.isNullOrBlank() || lease.length > 128) {
                    result.error("INVALID_CALL", "Invalid call identity", null)
                    return
                }
                val current = call
                if (current != null) {
                    result.success(current.id == id && current.lease == lease && service != null)
                    return
                }
                val host = activity.get()
                if (host == null || !visible || host.checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
                    Log.w("DilkiCall", "Service start rejected: visible activity and microphone grant required")
                    result.success(false)
                    return
                }
                val manager = host.getSystemService(NotificationManager::class.java)
                createChannel(manager, method.argument<String>("callLabel") ?: "Dilki")
                // Notification permission controls the drawer, not eligibility to run a
                // microphone foreground service. Denial must not turn screen lock into
                // a local DROPPED hang-up. Always supply the required FGS notification;
                // Android still exposes the service in Active apps when alerts are off.
                fun label(name: String) = method.argument<String>(name)?.take(120).orEmpty()
                call = ActiveCall(id, lease, label("peerName"), label("callLabel"), label("muteLabel"), label("unmuteLabel"), label("endLabel"))
                draining = false
                startResult = result
                try {
                    val intent = Intent(host, ActiveCallService::class.java).putExtra("lease", lease)
                    if (Build.VERSION.SDK_INT >= 26) host.startForegroundService(intent) else host.startService(intent)
                    handler.postDelayed({
                        if (call?.lease == lease && startResult != null) {
                            completeStart(false)
                            stop(host)
                        }
                    }, 6000)
                } catch (error: RuntimeException) {
                    Log.w("DilkiCall", "Foreground service launch failed", error)
                    completeStart(false)
                    stop(host)
                }
            }
            "update" -> {
                val current = call
                if (current != null && current.id == id && current.lease == lease) {
                    current.muted = method.argument<Boolean>("muted") ?: current.muted
                    service?.let { notify(it) }
                    updatePip()
                }
                result.success(null)
            }
            "mediaState" -> {
                val current = call
                if (current != null && current.id == id && current.lease == lease) {
                    current.window.active = method.argument<Boolean>("active") == true
                    current.window.video = method.argument<Boolean>("video") == true
                    cameraType(current, current.window.video && method.argument<Boolean>("cameraOn") == true)
                    updatePip()
                    presentation()
                }
                result.success(null)
            }
            "screen" -> {
                val current = call
                if (current != null && current.id == id && current.lease == lease) {
                    current.window.screen = method.argument<Boolean>("visible") == true
                    current.window.allowPip = method.argument<Boolean>("allowPip") != false
                    current.window.screenKnown = true
                    updatePip()
                    presentation()
                }
                result.success(null)
            }
            "minimize" -> {
                val current = call
                val host = activity.get()
                if (current == null || current.id != id || current.lease != lease || host == null || !visible || service == null || !current.window.active) {
                    result.success(false)
                } else if (method.argument<Boolean>("video") == true) result.success(enterPip(host))
                else result.success(host.moveTaskToBack(true))
            }
            "stop" -> {
                val current = call
                if (current != null && current.id == id && current.lease == lease) application?.let { stop(it) }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun createChannel(manager: NotificationManager, label: String) {
        if (Build.VERSION.SDK_INT >= 26) {
            manager.createNotificationChannel(NotificationChannel(CHANNEL, label, NotificationManager.IMPORTANCE_LOW).apply {
                setSound(null, null)
                enableVibration(false)
            })
        }
    }

    fun start(owner: ActiveCallService, intent: Intent?): Boolean {
        val current = call
        if (current == null || engine == null || intent?.getStringExtra("lease") != current.lease) return false
        service = owner
        return try {
            val notification = notification(owner, current)
            if (Build.VERSION.SDK_INT >= 30) owner.startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
            else owner.startForeground(NOTIFICATION_ID, notification)
            completeStart(true)
            Log.i("DilkiCall", "Foreground microphone service started")
            presentation()
            true
        } catch (error: RuntimeException) {
            Log.w("DilkiCall", "Foreground microphone service failed", error)
            completeStart(false)
            stop(owner)
            false
        }
    }

    private fun cameraType(current: ActiveCall, enabled: Boolean) {
        val owner = service ?: return
        val granted = owner.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED
        val permitted = enabled && granted && (visible || current.window.cameraArmed)
        if (current.window.cameraArmed == permitted) return
        try {
            if (Build.VERSION.SDK_INT >= 30) owner.startForeground(NOTIFICATION_ID, notification(owner, current),
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE or (if (permitted) ServiceInfo.FOREGROUND_SERVICE_TYPE_CAMERA else 0))
            current.window.cameraArmed = permitted
        } catch (_: RuntimeException) {
            current.window.cameraArmed = false
        }
    }

    private fun pipAvailable(host: Activity): Boolean {
        if (Build.VERSION.SDK_INT < 26 || !host.packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return false
        val mode = host.getSystemService(AppOpsManager::class.java).checkOpNoThrow(AppOpsManager.OPSTR_PICTURE_IN_PICTURE, Process.myUid(), host.packageName)
        return mode == AppOpsManager.MODE_ALLOWED || mode == AppOpsManager.MODE_DEFAULT
    }

    private fun pipParams(host: Activity, current: ActiveCall): PictureInPictureParams {
        val bounds = Rect()
        host.findViewById<android.view.View>(android.R.id.content).getGlobalVisibleRect(bounds)
        val builder = PictureInPictureParams.Builder().setAspectRatio(Rational(3, 4)).setSourceRectHint(bounds)
            .setActions(listOf(
                RemoteAction(Icon.createWithResource(host, R.drawable.ic_call_mute), if (current.muted) current.unmute else current.mute,
                    if (current.muted) current.unmute else current.mute, pending(host, current, "mute")),
                RemoteAction(Icon.createWithResource(host, R.drawable.ic_call_notification), current.end, current.end, pending(host, current, "end")),
            ))
        if (Build.VERSION.SDK_INT >= 31) builder.setAutoEnterEnabled(current.window.canEnter && service != null).setSeamlessResizeEnabled(true)
        return builder.build()
    }

    private fun updatePip() {
        val host = activity.get() ?: return
        val current = call ?: return
        if (!pipAvailable(host)) return
        current.window.locked = host.getSystemService(KeyguardManager::class.java).isKeyguardLocked
        try { host.setPictureInPictureParams(pipParams(host, current)) } catch (_: RuntimeException) { /* Optional capability. */ }
    }

    private fun enterPip(host: Activity): Boolean {
        val current = call ?: return false
        current.window.locked = host.getSystemService(KeyguardManager::class.java).isKeyguardLocked
        if (!pipAvailable(host) || !current.window.canEnter || service == null) return false
        current.window.transitioning = true
        presentation()
        return try {
            host.enterPictureInPictureMode(pipParams(host, current)).also {
                if (!it) { current.window.transitioning = false; presentation() }
            }
        } catch (_: RuntimeException) {
            current.window.transitioning = false
            presentation()
            false
        }
    }

    private fun presentation() {
        val current = call ?: return
        activity.get()?.let { current.window.locked = it.getSystemService(KeyguardManager::class.java).isKeyguardLocked }
        channel?.invokeMethod("presentation", mapOf("callId" to current.id, "lease" to current.lease,
            "compact" to current.window.compact, "pip" to current.window.pip, "cameraVisible" to current.window.cameraVisible))
    }

    private fun completeStart(ready: Boolean) {
        startResult?.success(ready)
        startResult = null
    }

    private fun pending(context: Context, current: ActiveCall, action: String): PendingIntent {
        val intent = Intent(context, if (action == "return") MainActivity::class.java else CallActionReceiver::class.java)
            .setAction("in.dilki.mobile.CALL_ACTION")
            .setData(Uri.Builder().scheme("dilki-call").authority("active").appendPath(current.id).appendPath(current.lease).appendPath(action).build())
            .putExtra("callId", current.id).putExtra("lease", current.lease).putExtra("action", action)
        if (action == "mute") intent.putExtra("muted", !current.muted)
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        return if (action == "return") PendingIntent.getActivity(context, 0, intent.addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP), flags)
        else PendingIntent.getBroadcast(context, 0, intent, flags)
    }

    @Suppress("DEPRECATION")
    private fun notification(context: Context, current: ActiveCall): Notification {
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL) else Notification.Builder(context)
        return builder.setSmallIcon(R.drawable.ic_call_notification)
            .setContentTitle(current.peer).setContentText(current.label)
            .setCategory(Notification.CATEGORY_CALL).setVisibility(Notification.VISIBILITY_PRIVATE)
            .setOngoing(true).setOnlyAlertOnce(true).setShowWhen(false)
            .setContentIntent(pending(context, current, "return"))
            .addAction(Notification.Action.Builder(null, if (current.muted) current.unmute else current.mute, pending(context, current, "mute")).build())
            .addAction(Notification.Action.Builder(null, current.end, pending(context, current, "end")).build())
            .build()
    }

    private fun notify(context: Context) {
        val current = call ?: return
        try {
            context.getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, notification(context, current))
        } catch (_: RuntimeException) {
            // A revoked notification permission must not crash a live media process.
        }
    }

    fun action(intent: Intent?) {
        val current = call ?: return
        if (intent?.getStringExtra("callId") != current.id || intent.getStringExtra("lease") != current.lease) return
        val action = intent.getStringExtra("action")
        if (action !in setOf("return", "mute", "end")) return
        val values = mutableMapOf<String, Any>("callId" to current.id, "lease" to current.lease, "action" to action!!)
        if (action == "mute") values["muted"] = intent.getBooleanExtra("muted", true)
        // An Activity retains its launch intent across resumes; consume this delivery once.
        intent.removeExtra("action")
        channel?.invokeMethod("action", values)
    }

    private fun stop(context: Context) {
        // Removing a pinned activity can destroy its host before Dart has sent its end
        // request. Retain the already-silent engine for a bounded network cleanup grace.
        draining = true
        // Remove auto-entry/actions before releasing this call. A terminated call must not
        // leave the ended screen in a floating activity over another app.
        val host = activity.get()
        if (host != null && Build.VERSION.SDK_INT >= 26) {
            try {
                val builder = PictureInPictureParams.Builder().setActions(emptyList())
                if (Build.VERSION.SDK_INT >= 31) builder.setAutoEnterEnabled(false)
                host.setPictureInPictureParams(builder.build())
                if (host.isInPictureInPictureMode) host.moveTaskToBack(true)
            } catch (_: RuntimeException) { /* End still releases media and service. */ }
        }
        call = null
        service = null
        completeStart(false)
        context.stopService(Intent(context, ActiveCallService::class.java))
        context.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
        releaseDetachedEngine()
    }

    private fun releaseDetachedEngine() {
        val old = engine ?: return
        // Give a detached Dart owner a bounded chance to finish its authenticated end request.
        handler.postDelayed({
            if (call == null && engine === old) {
                draining = false
                if (activity.get() == null) {
                    channel?.setMethodCallHandler(null)
                    channel = null
                    engine = null
                    old.destroy()
                }
            }
        }, 30000)
    }

    fun destroyed(owner: ActiveCallService) {
        if (service !== owner) return
        service = null
        val current = call ?: return
        channel?.invokeMethod("action", mapOf("callId" to current.id, "lease" to current.lease, "action" to "stopped"))
        completeStart(false)
        owner.getSystemService(NotificationManager::class.java).cancel(NOTIFICATION_ID)
        // Dart closes media and acknowledges stop. Bound cleanup if the isolate cannot respond.
        handler.postDelayed({ if (call?.lease == current.lease) stop(owner) }, 5000)
    }
}

class ActiveCallService : Service() {
    override fun onBind(intent: Intent?): IBinder? = null
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (!ActiveCallRuntime.start(this, intent)) stopSelf(startId)
        return START_NOT_STICKY
    }
    override fun onDestroy() {
        ActiveCallRuntime.destroyed(this)
        super.onDestroy()
    }
}

class CallActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) = ActiveCallRuntime.action(intent)
}
