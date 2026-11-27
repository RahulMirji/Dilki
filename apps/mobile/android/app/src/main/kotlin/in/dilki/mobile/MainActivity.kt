package `in`.dilki.mobile

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var videoEncoder: VerificationVideoEncoder? = null
    private var videoChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
