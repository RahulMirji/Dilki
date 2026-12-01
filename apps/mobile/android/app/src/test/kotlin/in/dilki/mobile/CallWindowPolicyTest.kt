package `in`.dilki.mobile

import org.junit.Assert.*
import org.junit.Test

class CallWindowPolicyTest {
    @Test fun translucentModalKeepsCameraButDisarmsPip() {
        val policy = CallWindowPolicy().apply { active = true; video = true; screen = true; screenKnown = true; cameraArmed = true; allowPip = false }
        assertTrue(policy.cameraVisible)
        assertFalse(policy.canEnter)
        policy.screen = false
        assertFalse(policy.cameraVisible)
    }
    private fun activeVideo() = CallWindowPolicy().apply { active = true; video = true; screen = true; screenKnown = true }
    @Test fun onlyAnActiveVisibleVideoCanEnter() {
        val state = activeVideo()
        assertTrue(state.canEnter)
        state.active = false; assertFalse(state.canEnter)
        state.active = true; state.video = false; assertFalse(state.canEnter)
        state.video = true; state.screen = false; assertFalse(state.canEnter)
    }
    @Test fun cameraNeedsForegroundOrPreviouslyArmedVisiblePip() {
        val state = activeVideo()
        assertTrue(state.cameraVisible)
        state.resumed = false; assertFalse(state.cameraVisible)
        state.pip = true; assertFalse(state.cameraVisible)
        state.cameraArmed = true; assertTrue(state.cameraVisible)
        state.pip = false; state.transitioning = true; assertTrue(state.cameraVisible)
    }
    @Test fun lockStashAndStopSuspendCameraDespitePip() {
        val state = activeVideo().apply { pip = true; cameraArmed = true; resumed = false }
        state.locked = true; assertFalse(state.cameraVisible); assertFalse(state.canEnter)
        state.locked = false; state.stashed = true; assertFalse(state.cameraVisible)
        state.stashed = false; state.started = false; assertFalse(state.cameraVisible); assertFalse(state.canEnter)
    }
    @Test fun otherScreensCannotRetainAnInvisibleCamera() {
        val state = activeVideo()
        state.screen = false
        assertFalse(state.cameraVisible)
        assertFalse(state.canEnter)
    }
}
