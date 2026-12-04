package `in`.dilki.mobile

/** FCM bounds transport lifetime; local hint expiry uses elapsed time, never device UTC. */
internal object ChatPushTiming {
    const val DAY = 86_400_000L

    fun expires(sent: Long, elapsed: Long): Long? {
        if (sent <= 0 || elapsed < 0 || elapsed > Long.MAX_VALUE - DAY) return null
        return elapsed + DAY
    }

    fun active(received: Long, expires: Long, elapsed: Long): Boolean =
        received >= 0 && elapsed >= received && expires > elapsed && expires - received == DAY
}
