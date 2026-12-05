package `in`.dilki.mobile

import java.net.URI

/** Only Razorpay's own test-bank error document is inspected, never a bank or card form. */
internal object CheckoutErrorPolicy {
    const val RATE_LIMIT_MARKER = "DILKI_CHECKOUT_RATE_LIMITED"

    fun isTestKey(key: String) = key.startsWith("rzp_test_")

    fun isTestBankPage(url: String): Boolean = try {
        val uri = URI(url)
        uri.scheme == "https" && uri.host == "api.razorpay.com" &&
            uri.userInfo == null && uri.port in listOf(-1, 443) &&
            uri.path.startsWith("/v1/gateway/mocksharp/")
    } catch (_: Exception) { false }

    fun isRateLimit(code: String, description: String) =
        code == "BAD_REQUEST_ERROR" && description.trim().equals("Too many requests", ignoreCase = true)
}
