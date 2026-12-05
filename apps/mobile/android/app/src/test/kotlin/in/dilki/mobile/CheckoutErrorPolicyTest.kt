package `in`.dilki.mobile

import org.junit.Assert.*
import org.junit.Test

class CheckoutErrorPolicyTest {
    @Test fun acceptsOnlyTheProvidersHttpsTestBank() {
        assertTrue(CheckoutErrorPolicy.isTestBankPage("https://api.razorpay.com/v1/gateway/mocksharp/payment/submit?key_id=rzp_test_example"))
        for (url in listOf(
            "http://api.razorpay.com/v1/gateway/mocksharp/payment/submit",
            "https://api.razorpay.com.attacker.test/v1/gateway/mocksharp/payment/submit",
            "https://attacker.test@api.razorpay.com/v1/gateway/mocksharp/payment/submit",
            "https://api.razorpay.com:444/v1/gateway/mocksharp/payment/submit",
            "https://api.razorpay.com/v1/payments",
            "https://bank.example/payment",
            "not a URL",
        )) assertFalse(url, CheckoutErrorPolicy.isTestBankPage(url))
    }
    @Test fun liveCheckoutIsExcluded() {
        assertTrue(CheckoutErrorPolicy.isTestKey("rzp_test_example"))
        assertFalse(CheckoutErrorPolicy.isTestKey("rzp_live_example"))
    }
    @Test fun onlyAnExplicitRateLimitEndsTheDocument() {
        assertTrue(CheckoutErrorPolicy.isRateLimit("BAD_REQUEST_ERROR", "Too many requests"))
        assertTrue(CheckoutErrorPolicy.isRateLimit("BAD_REQUEST_ERROR", " too many requests "))
        assertFalse(CheckoutErrorPolicy.isRateLimit("BAD_REQUEST_ERROR", "Payment pending"))
        assertFalse(CheckoutErrorPolicy.isRateLimit("", "Too many requests"))
    }
}
