package `in`.dilki.mobile

import org.junit.Assert.*
import org.junit.Test

class ChatPushTimingTest {
    @Test fun senderClockDoesNotControlLocalLifetime() {
        for (sent in listOf(1L, 1_799_999_999_000L, Long.MAX_VALUE)) {
            assertEquals(10_000L + ChatPushTiming.DAY, ChatPushTiming.expires(sent, 10_000L))
        }
    }

    @Test fun elapsedExpiryRejectsRebootAndExpiredHints() {
        val received = 10_000L
        val expires = ChatPushTiming.expires(1_799_999_999_000L, received)!!
        assertTrue(ChatPushTiming.active(received, expires, received + 100))
        assertFalse(ChatPushTiming.active(received, expires, received - 1))
        assertFalse(ChatPushTiming.active(received, expires, expires))
        assertFalse(ChatPushTiming.active(received, expires + 1, received))
    }

    @Test fun malformedTimingCannotOverflow() {
        assertNull(ChatPushTiming.expires(0, 1))
        assertNull(ChatPushTiming.expires(-1, 1))
        assertNull(ChatPushTiming.expires(1, -1))
        assertNull(ChatPushTiming.expires(1, Long.MAX_VALUE))
    }
}
