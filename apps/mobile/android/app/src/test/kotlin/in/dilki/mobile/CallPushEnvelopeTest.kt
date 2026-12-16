package `in`.dilki.mobile

import org.junit.Assert.*
import org.junit.Test

class CallPushEnvelopeTest {
    private val call = "cfd4d6ec-344d-47ba-912b-6d3aee5e0622"
    private val session = "c702e748-07d9-49df-8de0-628c12c04e19"
    private val data = mapOf("schema" to "1", "call_id" to call, "recipient_session_id" to session,
        "event" to "incoming", "mode" to "video", "expires_at_ms" to "30000", "caller_name" to "Peer")
    @Test fun acceptsCurrentScopedInvitation() {
        val invite = CallPushEnvelope.parse(data, session, 1000)!!
        assertEquals(call, invite.id)
        assertTrue(invite.video)
    }
    @Test fun rejectsOtherAccountsAndMalformedIdentity() {
        assertNull(CallPushEnvelope.parse(data, null, 1000))
        assertNull(CallPushEnvelope.parse(data, call, 1000))
        assertNull(CallPushEnvelope.parse(data + ("call_id" to "not-a-call"), session, 1000))
        assertNull(CallPushEnvelope.parse(data + ("schema" to "2"), session, 1000))
    }
    @Test fun rejectsExpiredAndUnboundedInvitations() {
        assertNull(CallPushEnvelope.parse(data, session, 30000))
        assertNull(CallPushEnvelope.parse(data + ("expires_at_ms" to "900000"), session, 1000))
    }
    @Test fun cancellationStillRemovesAnExpiredNotification() {
        assertEquals("cancel", CallPushEnvelope.parse(data + ("event" to "cancel"), session, 31000)?.event)
    }

    @Test fun senderLifetimeSurvivesClockSkewAndUsesElapsedDeadline() {
        val timed = data + ("sent_at_ms" to "1000")
        for (wall in listOf(-3_600_000L, 3_600_000L)) {
            val invite = CallPushEnvelope.parse(timed, session, wall, 12000, serverNow = 1000)!!
            assertEquals(41000L, invite.expires)
        }
        assertNull(CallPushEnvelope.parse(timed + ("sent_at_ms" to "30000"), session, 1000, 12000))
        assertNull(CallPushEnvelope.parse(timed + ("sent_at_ms" to "invalid"), session, 1000, 12000))
    }

    @Test fun delayedDeliveryConsumesTheOriginalServerDeadline() {
        val timed = data + ("sent_at_ms" to "1000")
        val invite = CallPushEnvelope.parse(timed, session, 3_600_000, 12000, serverNow = 26000)!!
        assertEquals(16000L, invite.expires)
        assertNull(CallPushEnvelope.parse(timed, session, -3_600_000, 12000, serverNow = 30000))
        assertNull(CallPushEnvelope.parse(timed, session, -3_600_000, 12000))
    }
}
