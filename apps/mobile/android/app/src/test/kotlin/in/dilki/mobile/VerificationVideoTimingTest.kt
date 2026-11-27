package `in`.dilki.mobile

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class VerificationVideoTimingTest {
    @Test
    fun aacPrimingDoesNotExtendThePresentedRecording() {
        // Actual emulator output: 16.496 s track with a negative AAC priming sample.
        assertTrue(VerificationVideoTiming.validPresentationSpan(-36_281, 16_473_106, 712))
        assertTrue(VerificationVideoTiming.validPresentationSpan(0, 14_966_667, 449))
    }

    @Test
    fun incompleteOrInvalidTimelinesStayRejected() {
        assertFalse(VerificationVideoTiming.validPresentationSpan(0, 9_411_267, 92))
        assertFalse(VerificationVideoTiming.validPresentationSpan(0, 16_600_000, 712))
        assertFalse(VerificationVideoTiming.validPresentationSpan(1_200_000, 16_473_106, 712))
        assertFalse(VerificationVideoTiming.validPresentationSpan(0, 15_000_000, 1))
    }

    @Test
    fun audioPaddingIsBoundedAndCapturedSpeechCannotBeDropped() {
        assertTrue(VerificationVideoTiming.preservesAudio(16_126_711, 16_106_500, 16_496_300))
        assertFalse(VerificationVideoTiming.preservesAudio(16_126_711, 16_106_500, 14_500_000))
        assertFalse(VerificationVideoTiming.preservesAudio(16_126_711, 16_106_500, 16_600_000))
    }
}
