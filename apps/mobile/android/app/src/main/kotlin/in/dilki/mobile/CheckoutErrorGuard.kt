package `in`.dilki.mobile

import android.app.Activity
import android.app.Application
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import com.razorpay.Checkout
import com.razorpay.CheckoutActivity
import org.json.JSONObject
import java.lang.ref.WeakReference

/** The SDK can strand a test-bank HTTP error without delivering its error callback.
 * Read only that error document and finish through the SDK's normal failure-result path.
 * Never replace its WebViewClient, inspect payment forms, or infer financial success.
 */
internal object CheckoutErrorGuard : Application.ActivityLifecycleCallbacks {
    private val handler = Handler(Looper.getMainLooper())
    private var installed = false
    private var checkout: WeakReference<CheckoutActivity>? = null
    private var poll: Runnable? = null

    fun install(application: Application) {
        if (installed) return
        installed = true
        application.registerActivityLifecycleCallbacks(this)
    }

    fun dismiss(): Boolean {
        val activity = checkout?.get() ?: return false
        if (activity.isFinishing || activity.isDestroyed) return false
        stop()
        val message = JSONObject().put("error", JSONObject()
            .put("code", "BAD_REQUEST_ERROR")
            .put("description", "Checkout timed out.")).toString()
        activity.destroy(Checkout.PAYMENT_CANCELED, message)
        return true
    }

    private fun stop() {
        poll?.let(handler::removeCallbacks)
        poll = null
    }

    override fun onActivityResumed(activity: Activity) {
        if (activity !is CheckoutActivity) return
        val key = try { JSONObject(activity.intent.getStringExtra("OPTIONS") ?: "{}").optString("key") }
            catch (_: Exception) { "" }
        if (!CheckoutErrorPolicy.isTestKey(key)) return
        stop()
        checkout = WeakReference(activity)
        val target = WeakReference(activity)
        val task = object : Runnable {
            override fun run() {
                val current = target.get() ?: return
                if (current.isFinishing || current.isDestroyed || poll !== this) return
                inspect(current)
                if (poll === this) handler.postDelayed(this, 750)
            }
        }
        poll = task
        handler.post(task)
    }

    private fun inspect(activity: CheckoutActivity) {
        for (index in 1..2) {
            try {
                if (!activity.isWebViewVisible(index)) continue
                val webView = activity.getWebView(index) ?: continue
                val url = webView.url ?: continue
                if (!CheckoutErrorPolicy.isTestBankPage(url)) continue
                webView.evaluateJavascript(
                    """(function(){try {
                        var text = document.body ? document.body.innerText.trim() : '';
                        if (text.length > 4096) return null;
                        var data = JSON.parse(text);
                        return data && data.error ? {code:data.error.code,description:data.error.description} : null;
                    } catch (_) { return null; }})()""".trimIndent(),
                ) { result ->
                    if (checkout?.get() !== activity || poll == null ||
                        activity.isFinishing || activity.isDestroyed || !activity.isWebViewVisible(index) ||
                        webView.url != url) return@evaluateJavascript
                    val error = try { JSONObject(result ?: "null") } catch (_: Exception) { return@evaluateJavascript }
                    if (!CheckoutErrorPolicy.isRateLimit(error.optString("code"), error.optString("description"))) {
                        return@evaluateJavascript
                    }
                    stop()
                    val message = JSONObject().put("error", JSONObject()
                        .put("code", "BAD_REQUEST_ERROR")
                        .put("description", CheckoutErrorPolicy.RATE_LIMIT_MARKER)).toString()
                    activity.destroy(Checkout.NETWORK_ERROR, message)
                }
            } catch (_: Exception) {
                // Optional inspection must never interfere with SDK navigation or completion.
            }
        }
    }

    override fun onActivityPaused(activity: Activity) {
        if (checkout?.get() === activity) stop()
    }
    override fun onActivityDestroyed(activity: Activity) {
        if (checkout?.get() === activity) { stop(); checkout = null }
    }
    override fun onActivityCreated(activity: Activity, state: Bundle?) = Unit
    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityStopped(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit
}
