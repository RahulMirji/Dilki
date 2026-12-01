package `in`.dilki.mobile

import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.app.PictureInPictureUiState
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var videoEncoder: VerificationVideoEncoder? = null
    private var videoChannel: MethodChannel? = null

    override fun provideFlutterEngine(context: Context): FlutterEngine? = ActiveCallRuntime.retainedEngine

    override fun shouldDestroyEngineWithHost(): Boolean = !ActiveCallRuntime.retains(flutterEngine)

    override fun onResume() {
        super.onResume()
        ActiveCallRuntime.visibility(this, true)
        CallPushRuntime.visibility(this, true)
        ActiveCallRuntime.action(intent)
        CallPushRuntime.action(this, intent)
    }

    override fun onPause() {
        CallPushRuntime.visibility(this, false)
        ActiveCallRuntime.visibility(this, false)
        super.onPause()
    }

    override fun onStart() {
        super.onStart()
        ActiveCallRuntime.started(this, true)
    }

    override fun onStop() {
        ActiveCallRuntime.started(this, false)
        super.onStop()
    }

    override fun onUserLeaveHint() {
        ActiveCallRuntime.leaveHint(this)
        super.onUserLeaveHint()
    }

    override fun onPictureInPictureModeChanged(inPip: Boolean, configuration: Configuration) {
        super.onPictureInPictureModeChanged(inPip, configuration)
        ActiveCallRuntime.pipChanged(this, inPip)
    }

    override fun onPictureInPictureUiStateChanged(state: PictureInPictureUiState) {
        super.onPictureInPictureUiStateChanged(state)
        ActiveCallRuntime.pipUiChanged(this, state.isStashed)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        ActiveCallRuntime.action(intent)
        CallPushRuntime.action(this, intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ActiveCallRuntime.attach(this, flutterEngine)
        CallPushRuntime.attach(applicationContext, flutterEngine)
        videoEncoder?.close()
        val encoder = VerificationVideoEncoder(applicationContext)
        videoEncoder = encoder
        videoChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "in.dilki.mobile/verification_video",
        ).also { it.setMethodCallHandler(encoder::handle) }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        releaseVideoEncoder()
        ActiveCallRuntime.detach(this)
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onDestroy() {
        releaseVideoEncoder()
        super.onDestroy()
    }

    private fun releaseVideoEncoder() {
        videoChannel?.setMethodCallHandler(null)
        videoChannel = null
        videoEncoder?.close()
        videoEncoder = null
    }
}
