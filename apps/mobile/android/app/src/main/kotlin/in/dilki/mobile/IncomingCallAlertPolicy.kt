package `in`.dilki.mobile

/** One ringing invite, shared between the visible incoming page and native notification. */
internal class IncomingCallAlertPolicy {
    var resumed = false
    var screenId: String? = null
    var invitation: CallPushEnvelope? = null

    fun notification(now: Long): CallPushEnvelope? = invitation?.takeIf {
        it.expires > now && !(resumed && screenId == it.id)
    }

    fun dismiss(id: String) {
        if (invitation?.id == id) invitation = null
    }

    fun action(action: String, invite: CallPushEnvelope) {
        if (action == "decline") dismiss(invite.id) else invitation = invite
    }

    fun clear() { invitation = null; screenId = null }
}
