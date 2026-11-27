package `in`.dilki.mobile

import kotlin.math.max

/** Timing rules shared by camera preparation and its JVM regression tests. */
internal object VerificationVideoTiming {
    fun validPresentationSpan(firstUs: Long, lastUs: Long, samples: Long): Boolean =
        samples >= 2 && firstUs in -1_000_000L..1_000_000L &&
            lastUs in 0L..16_500_000L &&
            lastUs - max(0L, firstUs) in 13_800_000L..16_500_000L

    fun preservesAudio(sourceVideoUs: Long, sourceAudioUs: Long, preparedAudioUs: Long): Boolean =
        preparedAudioUs in 14_000_000L..16_500_000L &&
            preparedAudioUs >= sourceAudioUs - 300_000 &&
            preparedAudioUs <= max(sourceVideoUs, sourceAudioUs) + 500_000
}
