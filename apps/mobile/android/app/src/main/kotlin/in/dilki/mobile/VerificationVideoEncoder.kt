package `in`.dilki.mobile

import android.content.Context
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Log
import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.Metadata
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.ChannelMixingAudioProcessor
import androidx.media3.common.audio.ChannelMixingMatrix
import androidx.media3.common.audio.SonicAudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.container.Mp4TimestampData
import androidx.media3.effect.FrameDropEffect
import androidx.media3.effect.Presentation
import androidx.media3.transformer.AudioEncoderSettings
import androidx.media3.transformer.Composition
import androidx.media3.transformer.DefaultEncoderFactory
import androidx.media3.transformer.EditedMediaItem
import androidx.media3.transformer.Effects
import androidx.media3.transformer.ExportException
import androidx.media3.transformer.ExportResult
import androidx.media3.muxer.BufferInfo
import androidx.media3.muxer.Mp4Muxer
import androidx.media3.muxer.Muxer
import androidx.media3.muxer.SeekableMuxerOutput
import androidx.media3.transformer.Transformer
import androidx.media3.transformer.VideoEncoderSettings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import com.google.common.collect.ImmutableList
import java.io.File
import java.io.FileOutputStream
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.util.concurrent.CancellationException
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/** Private, bounded preparation of the exact clip that will be reviewed and uploaded. */
@androidx.annotation.OptIn(UnstableApi::class)
class VerificationVideoEncoder(private val context: Context) {
    private val main = Handler(Looper.getMainLooper())
    private val thread = HandlerThread("verification-video").apply { start() }
    private val worker = Handler(thread.looper)
    private var active: Job? = null
    private var closed = false

    private class Job(
        val inputPath: String,
        val outputPath: String,
        val result: MethodChannel.Result,
    ) {
        val finished = AtomicBoolean(false)
        var output: File? = null
        var transformer: Transformer? = null
        var attempt = 0
        lateinit var deadline: Runnable
    }

    private data class Clip(
        val displayWidth: Int,
        val displayHeight: Int,
        val durationUs: Long,
        val audioDurationUs: Long,
    )
    private class InvalidVideo(val reason: String = "INVALID") : Exception(reason)

    private class PrivateMuxerFactory : Muxer.Factory {
        override fun create(path: String): Muxer {
            val stream = FileOutputStream(path)
            val muxer = try {
                // Local review reads a complete file. Avoid the default 400 KB
                // streaming reservation; the server fast-starts published copies.
                Mp4Muxer.Builder(SeekableMuxerOutput.of(stream))
                    .setAttemptStreamableOutputEnabled(false)
                    .build()
            } catch (error: Exception) {
                stream.close()
                throw error
            }
            muxer.addMetadataEntry(Mp4TimestampData(0, 0))
            return object : Muxer {
                override fun addTrack(format: Format) = muxer.addTrack(format)
                override fun writeSampleData(trackId: Int, buffer: ByteBuffer, info: BufferInfo) =
                    muxer.writeSampleData(trackId, buffer, info)
                override fun addMetadataEntry(entry: Metadata.Entry) {
                    // Orientation is encoded into pixels; retain no source metadata.
                }
                override fun close() = muxer.close()
            }
        }

        override fun getSupportedSampleMimeTypes(trackType: Int): ImmutableList<String> = when (trackType) {
            C.TRACK_TYPE_VIDEO -> Mp4Muxer.SUPPORTED_VIDEO_SAMPLE_MIME_TYPES
            C.TRACK_TYPE_AUDIO -> Mp4Muxer.SUPPORTED_AUDIO_SAMPLE_MIME_TYPES
            else -> ImmutableList.of()
        }

        override fun supportsWritingNegativeTimestampsInEditList() = true
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "validate" -> validateRecording(call, result)
            "prepare" -> prepare(call, result)
            "cancel" -> {
                val job = active
                val matches = job != null && job.outputPath == call.argument<Any?>("outputPath") as? String
                if (matches && job != null) failOnMain(job, "VIDEO_PREPARATION_FAILED")
                result.success(matches)
            }
            else -> result.notImplemented()
        }
    }

    private fun validateRecording(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("inputPath")
        if (path == null || closed) {
            result.error("VIDEO_INVALID", "Invalid verification recording.", null)
            return
        }
        worker.post {
            try {
                val input = privateFile(path)
                if (!input.isFile || input.length() !in 12L..15_000_000L) throw InvalidVideo("SOURCE_FILE")
                // A camera can finalize successfully after its video stream stalls.
                // Check both real tracks before treating the take as reviewable.
                inspect(input, null, prepared = false)
                main.post { result.success(null) }
            } catch (error: Exception) {
                if (error is InvalidVideo) Log.w("VerificationVideoEncoder", "VIDEO_INVALID ${error.reason}")
                main.post { result.error("VIDEO_INVALID", "The camera recording is incomplete. Record again.", null) }
            }
        }
    }

    private fun prepare(call: MethodCall, result: MethodChannel.Result) {
        val inputPath = call.argument<Any?>("inputPath") as? String
        val outputPath = call.argument<Any?>("outputPath") as? String
        if (inputPath == null || outputPath == null) {
            result.error("VIDEO_INVALID", "Invalid verification video.", null)
            return
        }
        if (closed || active != null) {
            result.error("VIDEO_PREPARATION_FAILED", "Video preparation is unavailable.", null)
            return
        }
        val job = Job(inputPath, outputPath, result)
        job.deadline = Runnable { failOnMain(job, "VIDEO_PREPARATION_FAILED") }
        active = job
        main.postDelayed(job.deadline, 90_000)
        worker.post {
            try {
                val input = privateFile(inputPath)
                val output = privateFile(outputPath)
                if (!input.isFile || input == output || input.length() !in 12L..15_000_000L) throw InvalidVideo("SOURCE_FILE")
                if (output.parentFile?.isDirectory != true || !output.createNewFile()) throw InvalidVideo("OUTPUT_FILE")
                job.output = output
                output.setReadable(false, false)
                output.setReadable(true, true)
                output.setWritable(false, false)
                output.setWritable(true, true)
                val source = inspect(input, job, prepared = false)
                checkCurrent(job)
                export(job, input, source, 900_000)
            } catch (error: Exception) {
                if (error is InvalidVideo) Log.w("VerificationVideoEncoder", "VIDEO_INVALID ${error.reason}")
                failure(job, if (error is InvalidVideo) "VIDEO_INVALID" else "VIDEO_PREPARATION_FAILED")
            }
        }
    }

    private fun export(job: Job, input: File, source: Clip, bitrate: Int) {
        checkCurrent(job)
        val attempt = ++job.attempt
        val mono = ChannelMixingAudioProcessor().apply {
            putChannelMixingMatrix(ChannelMixingMatrix.createForConstantGain(1, 1))
            putChannelMixingMatrix(ChannelMixingMatrix.createForConstantGain(2, 1))
        }
        val resampler = SonicAudioProcessor().apply { setOutputSampleRateHz(44_100) }
        val item = EditedMediaItem.Builder(MediaItem.fromUri(Uri.fromFile(input)))
            .setEffects(
                Effects(
                    listOf(mono, resampler),
                    listOf(
                        Presentation.createForShortSide(720),
                        // Keep full audio and duration when a codec overshoots its
                        // bitrate target. Fifteen fps remains valid for verification.
                        FrameDropEffect.createDefaultFrameDropEffect(if (bitrate == 900_000) 30f else 15f),
                    ),
                ),
            )
            .build()
        // Non-default encoder settings force encoding even for already-H.264/AAC clips.
        val encoders = DefaultEncoderFactory.Builder(context)
            .setEnableFallback(false)
            .setRequestedVideoEncoderSettings(
                VideoEncoderSettings.Builder()
                    .setBitrate(bitrate)
                    .setBitrateMode(MediaCodecInfo.EncoderCapabilities.BITRATE_MODE_CBR)
                    .setiFrameIntervalSeconds(1f)
                    .build(),
            )
            .setRequestedAudioEncoderSettings(AudioEncoderSettings.Builder().setBitrate(64_000).build())
            .build()
        val transformer = Transformer.Builder(context)
            .setLooper(thread.looper)
            .setPortraitEncodingEnabled(true)
            .setVideoMimeType(MimeTypes.VIDEO_H264)
            .setAudioMimeType(MimeTypes.AUDIO_AAC)
            .setEncoderFactory(encoders)
            .setMuxerFactory(PrivateMuxerFactory())
            .addListener(object : Transformer.Listener {
                override fun onCompleted(composition: Composition, exportResult: ExportResult) {
                    if (attempt != job.attempt || job.finished.get()) return
                    job.transformer = null
                    try {
                        checkCurrent(job)
                        val output = job.output ?: throw InvalidVideo()
                        if (output.length() > 2_000_000) {
                            Log.w("VerificationVideoEncoder", "VIDEO_SIZE_LIMIT bytes=${output.length()} bitrate=$bitrate")
                            if (bitrate == 900_000) {
                                if (!output.delete() || !output.createNewFile()) throw InvalidVideo()
                                export(job, input, source, 650_000)
                            } else failure(job, "VIDEO_TOO_LARGE")
                            return
                        }
                        val prepared = inspect(output, job, prepared = true)
                        val inputAspect = source.displayWidth.toDouble() / source.displayHeight
                        val outputAspect = prepared.displayWidth.toDouble() / prepared.displayHeight
                        if (abs(inputAspect - outputAspect) > 0.02 ||
                            abs(source.durationUs - prepared.durationUs) > 300_000) throw InvalidVideo()
                        // Compare audio to the captured track, rather than assuming
                        // camera audio and video have identical start/end times.
                        // AAC priming/padding can extend it; captured speech must remain.
                        if (!VerificationVideoTiming.preservesAudio(source.durationUs, source.audioDurationUs, prepared.audioDurationUs)) {
                            throw InvalidVideo("AUDIO_DURATION")
                        }
                        main.post {
                            if (job.finished.compareAndSet(false, true)) {
                                main.removeCallbacks(job.deadline)
                                if (active === job) active = null
                                // Return the caller's validated path, preserving Android cache aliases.
                                job.result.success(mapOf("path" to job.outputPath, "size" to output.length()))
                            } else worker.post { cleanup(job) }
                        }
                    } catch (error: Exception) {
                        if (error is InvalidVideo) Log.w("VerificationVideoEncoder", "VIDEO_INVALID ${error.reason}")
                        failure(job, if (error is InvalidVideo) "VIDEO_INVALID" else "VIDEO_PREPARATION_FAILED")
                    }
                }

                override fun onError(composition: Composition, exportResult: ExportResult, exportException: ExportException) {
                    if (attempt != job.attempt || job.finished.get()) return
                    job.transformer = null
                    failure(job, "VIDEO_PREPARATION_FAILED")
                }
            })
            .build()
        job.transformer = transformer
        transformer.start(item, job.output!!.path)
    }

    private fun privateFile(path: String): File {
        val file = File(path).canonicalFile
        val root = context.cacheDir.canonicalFile.toPath()
        if (!file.toPath().startsWith(root) || file.parentFile == null) throw InvalidVideo()
        return file
    }

    /** Validate actual tracks and sample timing, rather than trusting declared MIME or frame rate. */
    private fun inspect(file: File, job: Job?, prepared: Boolean): Clip {
        checkCurrent(job)
        RandomAccessFile(file, "r").use {
            it.seek(4)
            if (it.readInt() != 0x66747970) throw InvalidVideo()
        }
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(file.path)
            if (extractor.trackCount != 2) throw InvalidVideo("TRACK_COUNT")
            var video: MediaFormat? = null
            var audio: MediaFormat? = null
            var videoSamples = 0L
            for (index in 0 until extractor.trackCount) {
                val format = extractor.getTrackFormat(index)
                val mime = format.getString(MediaFormat.KEY_MIME) ?: throw InvalidVideo()
                val isVideo = mime.startsWith("video/")
                if (isVideo) {
                    if (video != null || mime !in if (prepared) setOf("video/avc") else setOf("video/avc", "video/hevc")) throw InvalidVideo("VIDEO_CODEC")
                    video = format
                } else {
                    if (audio != null || mime !in if (prepared) setOf("audio/mp4a-latm") else setOf("audio/mp4a-latm", "audio/3gpp", "audio/amr-wb")) throw InvalidVideo("AUDIO_CODEC")
                    audio = format
                    if (format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) !in 1..2) throw InvalidVideo()
                    if (prepared && format.getInteger(MediaFormat.KEY_CHANNEL_COUNT) != 1) throw InvalidVideo()
                }
                val duration = format.getLong(MediaFormat.KEY_DURATION)
                if (duration !in 14_000_000L..16_500_000L) {
                    Log.w("VerificationVideoEncoder", "VIDEO_TRACK_TIMING prepared=$prepared mime=$mime durationUs=$duration")
                    throw InvalidVideo("TRACK_DURATION")
                }
                var count = 0L
                var first = Long.MAX_VALUE
                var last = -1L
                // A fresh extractor avoids audio-only seeks inheriting the exhausted
                // video track's position on device-specific MPEG4 extractors.
                val samples = MediaExtractor()
                try {
                    samples.setDataSource(file.path)
                    samples.selectTrack(index)
                    // Audio priming can have a valid negative presentation time.
                    // Track index, rather than timestamp sign, indicates end of input.
                    while (samples.sampleTrackIndex >= 0) {
                        checkCurrent(job)
                        first = min(first, samples.sampleTime)
                        last = max(last, samples.sampleTime)
                        if (++count > 10_000 || samples.sampleTime !in -1_000_000L..16_500_000L) throw InvalidVideo("SAMPLE_TIME")
                        if (!samples.advance()) break
                    }
                } finally {
                    samples.release()
                }
                // Negative timestamps are decoder priming, outside the presented
                // recording. Exclude that padding from the visible timeline span.
                if (!VerificationVideoTiming.validPresentationSpan(first, last, count)) {
                    Log.w("VerificationVideoEncoder", "VIDEO_SAMPLE_TIMING prepared=$prepared mime=$mime samples=$count first=$first last=$last duration=$duration")
                    throw InvalidVideo("SAMPLE_DURATION_${if (isVideo) "VIDEO" else "AUDIO"}")
                }
                if (isVideo) videoSamples = count
            }
            val v = video ?: throw InvalidVideo()
            if (audio == null) throw InvalidVideo()
            val width = v.getInteger(MediaFormat.KEY_WIDTH)
            val height = v.getInteger(MediaFormat.KEY_HEIGHT)
            if (min(width, height) < 720 || max(width, height) > 1920) throw InvalidVideo("DIMENSIONS")
            val duration = v.getLong(MediaFormat.KEY_DURATION)
            val audioDuration = audio.getLong(MediaFormat.KEY_DURATION)
            val fps = videoSamples * 1_000_000.0 / duration
            // Camera capture is variable-rate, especially on emulators or busy
            // devices. Preserve its real timing here; the server publishes 30 fps.
            if (fps !in 5.0..60.5) {
                Log.w("VerificationVideoEncoder", "VIDEO_FRAME_RATE fps=$fps prepared=$prepared")
                throw InvalidVideo("FRAME_RATE")
            }
            val metadata = MediaMetadataRetriever()
            try {
                metadata.setDataSource(file.path)
                if (prepared && metadata.extractMetadata(MediaMetadataRetriever.METADATA_KEY_LOCATION) != null) throw InvalidVideo()
                val rotation = metadata.extractMetadata(MediaMetadataRetriever.METADATA_KEY_VIDEO_ROTATION)?.toIntOrNull() ?: 0
                if (rotation !in setOf(0, 90, 180, 270)) throw InvalidVideo()
                if (prepared && rotation != 0) throw InvalidVideo("OUTPUT_ROTATION")
                return if (rotation % 180 == 0) Clip(width, height, duration, audioDuration) else Clip(height, width, duration, audioDuration)
            } finally {
                metadata.release()
            }
        } finally {
            extractor.release()
        }
    }

    private fun checkCurrent(job: Job?) {
        if (closed || job?.finished?.get() == true) throw CancellationException()
    }

    private fun cleanup(job: Job) {
        ++job.attempt
        runCatching { job.transformer?.cancel() }
        job.transformer = null
        runCatching { job.output?.delete() }
    }

    private fun failure(job: Job, code: String) {
        if (job.finished.get()) return
        cleanup(job)
        main.post { failOnMain(job, code) }
    }

    private fun failOnMain(job: Job, code: String) {
        if (!job.finished.compareAndSet(false, true)) return
        main.removeCallbacks(job.deadline)
        if (active === job) active = null
        job.result.error(code, "Could not prepare the verification video.", null)
        worker.post { cleanup(job) }
    }

    fun close() {
        if (closed) return
        closed = true
        active?.let { failOnMain(it, "VIDEO_PREPARATION_FAILED") }
        thread.quitSafely()
    }
}
