package `in`.dilki.mobile

import org.junit.Assert.*
import org.junit.Test

class IncomingCallAlertPolicyTest {
    private fun invite(id: String = "current") = CallPushEnvelope(id, "session", "incoming", 30_000, false, "Caller")

    @Test fun openAndAnswerPreserveColdStartInviteForRelockButDeclineRetiresIt() {
        for (action in listOf("open", "answer")) {
            val policy = IncomingCallAlertPolicy().apply { resumed = true; screenId = "current" }
            policy.action(action, invite())
            assertNull(policy.notification(1000))
            policy.resumed = false
            assertNotNull(policy.notification(2000))
            policy.action("decline", invite())
            assertNull(policy.notification(2000))
        }
    }

    @Test fun incomingPageSuppressesDuplicateAndScreenLockRestoresAlert() {
        val policy = IncomingCallAlertPolicy().apply { screenId = "current"; resumed = true; invitation = invite() }
        assertNull(policy.notification(1000))
        policy.resumed = false
        assertEquals("current", policy.notification(2000)?.id)
        policy.resumed = true
        assertNull(policy.notification(3000))
    }

    @Test fun pushBeforePageAndPushAfterPageHaveSameVisibleResult() {
        val policy = IncomingCallAlertPolicy().apply { resumed = true; invitation = invite() }
        assertNotNull(policy.notification(1000))
        policy.screenId = "current"
        assertNull(policy.notification(1000))
        policy.invitation = invite()
        assertNull(policy.notification(1000))
    }

    @Test fun expiredOrDismissedInviteCannotReturnOnLock() {
        val policy = IncomingCallAlertPolicy().apply { invitation = invite() }
        assertNull(policy.notification(30_000))
        policy.dismiss("current")
        assertNull(policy.notification(1000))
    }

    @Test fun oldPageOrOldCancellationCannotHideNewInviteAndLogoutClearsIt() {
        val policy = IncomingCallAlertPolicy().apply { resumed = true; screenId = "old"; invitation = invite() }
        policy.dismiss("old")
        assertEquals("current", policy.notification(1000)?.id)
        policy.clear()
        assertNull(policy.notification(1000))
        assertNull(policy.screenId)
    }
}
