import AVFoundation
import AudioToolbox
import CoreMedia
import Foundation

enum VerificationVideoEncodingError: Error {
  case invalidPath, invalidInput, busy, cancelled, timedOut, encodingFailed, invalidOutput, outputTooLarge

  var code: String {
    switch self {
    case .invalidPath: return "VIDEO_PREPARATION_INVALID_PATH"
    case .invalidInput: return "VIDEO_PREPARATION_INVALID_INPUT"
    case .busy: return "VIDEO_PREPARATION_BUSY"
    case .cancelled: return "VIDEO_PREPARATION_CANCELLED"
    case .timedOut: return "VIDEO_PREPARATION_TIMEOUT"
    case .outputTooLarge: return "VIDEO_PREPARATION_TOO_LARGE"
    case .encodingFailed, .invalidOutput: return "VIDEO_PREPARATION_FAILED"
    }
  }
}

/// One offline preparation at a time. Only private cache files cross this boundary.
/// Fresh writer inputs deliberately omit source metadata, chapters and extra tracks.
final class VerificationVideoEncoder {
  typealias Completion = (Result<[String: Any], VerificationVideoEncodingError>) -> Void
  private let queue = DispatchQueue(label: "in.dilki.verification-video.control", qos: .userInitiated)
  private let lock = NSLock()
  private var active: VerificationEncodingJob?

  func prepare(inputPath: String, outputPath: String, completion: @escaping Completion) {
    queue.async { [weak self] in
      guard let self = self else {
        DispatchQueue.main.async { completion(.failure(.cancelled)) }
        return
      }
      self.lock.lock()
      let busy = self.active != nil
      self.lock.unlock()
      if busy {
        DispatchQueue.main.async { completion(.failure(.busy)) }
        return
      }
      do {
        let input = try Self.cacheURL(inputPath), output = try Self.cacheURL(outputPath)
        let files = FileManager.default
        guard input != output, output.pathExtension.lowercased() == "mp4",
              (try? files.attributesOfItem(atPath: output.path)) == nil,
              try files.attributesOfItem(atPath: input.path)[.type] as? FileAttributeType == .typeRegular,
              try files.attributesOfItem(atPath: output.deletingLastPathComponent().path)[.type] as? FileAttributeType == .typeDirectory else {
          throw VerificationVideoEncodingError.invalidPath
        }
        let job = VerificationEncodingJob(input: input, output: output, queue: self.queue) { [weak self] outcome in
          if let self = self {
            self.lock.lock()
            self.active = nil
            self.lock.unlock()
          }
          // Keep the validated caller path; iOS cache roots can resolve through /private aliases.
          let reply = outcome.map { prepared -> [String: Any] in
            var result = prepared
            result["path"] = outputPath
            return result
          }
          DispatchQueue.main.async { completion(reply) }
        }
        self.lock.lock()
        self.active = job
        self.lock.unlock()
        job.start()
      } catch {
        DispatchQueue.main.async { completion(.failure(.invalidPath)) }
      }
    }
  }

  func cancel(outputPath: String, completion: @escaping (Bool) -> Void) {
    queue.async { [weak self] in
      guard let self = self else {
        DispatchQueue.main.async { completion(false) }
        return
      }
      self.lock.lock()
      let job = self.active
      self.lock.unlock()
      let matches = (try? Self.cacheURL(outputPath)) == job?.output
      if matches { job?.abort(.cancelled) }
      DispatchQueue.main.async { completion(matches && job != nil) }
    }
  }

  private static func cacheURL(_ path: String) throws -> URL {
    guard path.hasPrefix("/"), !path.contains("\0") else { throw VerificationVideoEncodingError.invalidPath }
    let url = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
    let files = FileManager.default
    let roots = [files.temporaryDirectory] + files.urls(for: .cachesDirectory, in: .userDomainMask)
    guard roots.contains(where: {
      let root = $0.standardizedFileURL.resolvingSymlinksInPath().path
      return url.path.hasPrefix(root.hasSuffix("/") ? root : root + "/")
    }) else { throw VerificationVideoEncodingError.invalidPath }
    return url
  }

  deinit {
    lock.lock()
    let job = active
    active = nil
    lock.unlock()
    if let job = job { queue.async { job.abort(.cancelled) } }
  }
}

private final class VerificationEncodingJob {
  let output: URL
  private let input: URL
  private let queue: DispatchQueue
  private let completion: VerificationVideoEncoder.Completion
  private let videoQueue = DispatchQueue(label: "in.dilki.verification-video.video", qos: .userInitiated)
  private let audioQueue = DispatchQueue(label: "in.dilki.verification-video.audio", qos: .userInitiated)
  private let stopLock = NSLock()
  private var stopped = false
  private var finished = false
  private var ownsOutput = false
  private var deadline: DispatchSourceTimer?
  private var source: AVURLAsset?
  private var reader: AVAssetReader?
  private var writer: AVAssetWriter?
  private var composition: AVMutableComposition?
  private var videoComposition: AVMutableVideoComposition?
  private var dimensions = CGSize.zero
  private var duration = CMTime.zero
  private var attempt = 0
  private var completedLanes = 0
  private var laneGeneration = 0
  private let limit = 2_000_000

  init(input: URL, output: URL, queue: DispatchQueue, completion: @escaping VerificationVideoEncoder.Completion) {
    self.input = input
    self.output = output
    self.queue = queue
    self.completion = completion
  }

  func start() {
    let timer = DispatchSource.makeTimerSource(queue: queue)
    timer.schedule(deadline: .now() + 90)
    timer.setEventHandler { [weak self] in self?.abort(.timedOut) }
    deadline = timer
    timer.resume()
    let asset = AVURLAsset(url: input, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
    source = asset
    load(asset, keys: ["tracks", "duration", "playable", "hasProtectedContent"]) { [weak self] loaded in
      guard let self = self, !self.finished else { return }
      guard loaded, asset.isPlayable, !asset.hasProtectedContent,
            self.validDuration(asset.duration) else { self.abort(.invalidInput); return }
      let videos = asset.tracks(withMediaType: .video), audios = asset.tracks(withMediaType: .audio)
      guard videos.count == 1, audios.count == 1 else { self.abort(.invalidInput); return }
      let video = videos[0], audio = audios[0]
      self.load(video, keys: ["naturalSize", "preferredTransform", "timeRange"]) { videoLoaded in
        guard !self.finished else { return }
        guard videoLoaded else { self.abort(.invalidInput); return }
        self.load(audio, keys: ["timeRange"]) { audioLoaded in
          guard !self.finished else { return }
          guard audioLoaded else { self.abort(.invalidInput); return }
          do { try self.configure(video: video, audio: audio); try self.encode() }
          catch { self.abort(.invalidInput) }
        }
      }
    }
  }

  private func load(_ object: AVAsynchronousKeyValueLoading, keys: [String], completion: @escaping (Bool) -> Void) {
    object.loadValuesAsynchronously(forKeys: keys) { [weak self] in
      guard let self = self else { return }
      self.queue.async {
        guard !self.finished else { return }
        let loaded = keys.allSatisfy { key in
          var error: NSError?
          return object.statusOfValue(forKey: key, error: &error) == .loaded
        }
        completion(loaded)
      }
    }
  }

  private func validDuration(_ time: CMTime) -> Bool {
    let seconds = CMTimeGetSeconds(time)
    return seconds.isFinite && seconds >= 14 && seconds <= 16.5
  }

  private func configure(video: AVAssetTrack, audio: AVAssetTrack) throws {
    guard validDuration(video.timeRange.duration), validDuration(audio.timeRange.duration) else {
      throw VerificationVideoEncodingError.invalidInput
    }
    let start = CMTimeMaximum(video.timeRange.start, audio.timeRange.start)
    let end = CMTimeMinimum(CMTimeRangeGetEnd(video.timeRange), CMTimeRangeGetEnd(audio.timeRange))
    duration = CMTimeSubtract(end, start)
    guard validDuration(duration) else { throw VerificationVideoEncodingError.invalidInput }
    if let original = source?.duration,
       abs(CMTimeGetSeconds(original) - CMTimeGetSeconds(duration)) > 0.3 {
      throw VerificationVideoEncodingError.invalidInput
    }
    let natural = video.naturalSize, transform = video.preferredTransform
    let bounds = CGRect(origin: .zero, size: natural).applying(transform)
    guard natural.width.isFinite, natural.height.isFinite, bounds.width.isFinite, bounds.height.isFinite,
          natural.width > 0, natural.height > 0, natural.width * natural.height <= 36_000_000,
          bounds.width > 0, bounds.height > 0 else { throw VerificationVideoEncodingError.invalidInput }
    let scale = 720 / min(bounds.width, bounds.height)
    let width = floor(bounds.width * scale / 2) * 2, height = floor(bounds.height * scale / 2) * 2
    guard min(width, height) == 720, max(width, height) <= 1920 else { throw VerificationVideoEncodingError.invalidInput }
    dimensions = CGSize(width: width, height: height)
    let composition = AVMutableComposition()
    guard let videoTrack = composition.addMutableTrack(withMediaType: .video, preferredTrackID: kCMPersistentTrackID_Invalid),
          let audioTrack = composition.addMutableTrack(withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid) else {
      throw VerificationVideoEncodingError.encodingFailed
    }
    let range = CMTimeRange(start: start, duration: duration)
    try videoTrack.insertTimeRange(range, of: video, at: .zero)
    try audioTrack.insertTimeRange(range, of: audio, at: .zero)
    let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: videoTrack)
    let normalized = transform.concatenating(CGAffineTransform(translationX: -bounds.minX, y: -bounds.minY))
      .concatenating(CGAffineTransform(scaleX: width / bounds.width, y: height / bounds.height))
    layer.setTransform(normalized, at: .zero)
    let instruction = AVMutableVideoCompositionInstruction()
    instruction.timeRange = CMTimeRange(start: .zero, duration: duration)
    instruction.layerInstructions = [layer]
    let rendered = AVMutableVideoComposition()
    rendered.renderSize = dimensions
    rendered.frameDuration = CMTime(value: 1, timescale: 30)
    rendered.instructions = [instruction]
    self.composition = composition
    self.videoComposition = rendered
  }

  private func encode() throws {
    guard !finished, let composition = composition, let rendered = videoComposition,
          let video = composition.tracks(withMediaType: .video).first,
          let audio = composition.tracks(withMediaType: .audio).first else { throw VerificationVideoEncodingError.encodingFailed }
    let reader = try AVAssetReader(asset: composition)
    let videoOutput = AVAssetReaderVideoCompositionOutput(videoTracks: [video], videoSettings: [
      kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
    ])
    videoOutput.videoComposition = rendered
    videoOutput.alwaysCopiesSampleData = false
    let audioOutput = AVAssetReaderAudioMixOutput(audioTracks: [audio], audioSettings: [
      AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 44_100, AVNumberOfChannelsKey: 1,
      AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false,
      AVLinearPCMIsNonInterleaved: false,
    ])
    audioOutput.alwaysCopiesSampleData = false
    guard reader.canAdd(videoOutput), reader.canAdd(audioOutput) else { throw VerificationVideoEncodingError.encodingFailed }
    reader.add(videoOutput)
    reader.add(audioOutput)
    reader.timeRange = CMTimeRange(start: .zero, duration: duration)
    let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
    ownsOutput = true
    self.reader = reader
    self.writer = writer
    writer.metadata = []
    writer.shouldOptimizeForNetworkUse = true
    let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: Int(dimensions.width), AVVideoHeightKey: Int(dimensions.height),
      AVVideoCompressionPropertiesKey: [
        AVVideoAverageBitRateKey: attempt == 0 ? 900_000 : 650_000,
        AVVideoExpectedSourceFrameRateKey: 30, AVVideoMaxKeyFrameIntervalKey: 60,
        AVVideoProfileLevelKey: AVVideoProfileLevelH264MainAutoLevel, AVVideoAllowFrameReorderingKey: false,
      ],
    ])
    let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: [
      AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44_100,
      AVNumberOfChannelsKey: 1, AVEncoderBitRateKey: 64_000,
    ])
    videoInput.expectsMediaDataInRealTime = false
    audioInput.expectsMediaDataInRealTime = false
    videoInput.metadata = []
    audioInput.metadata = []
    guard writer.canAdd(videoInput), writer.canAdd(audioInput) else { throw VerificationVideoEncodingError.encodingFailed }
    writer.add(videoInput)
    writer.add(audioInput)
    guard writer.startWriting() else { throw VerificationVideoEncodingError.encodingFailed }
    writer.startSession(atSourceTime: .zero)
    guard reader.startReading() else { throw VerificationVideoEncodingError.encodingFailed }
    completedLanes = 0
    laneGeneration += 1
    let generation = laneGeneration
    pump(input: videoInput, output: videoOutput, queue: videoQueue, generation: generation)
    pump(input: audioInput, output: audioOutput, queue: audioQueue, generation: generation)
  }

  private func pump(input: AVAssetWriterInput, output: AVAssetReaderOutput, queue lane: DispatchQueue, generation: Int) {
    input.requestMediaDataWhenReady(on: lane) { [weak self] in
      guard let self = self else { return }
      while input.isReadyForMoreMediaData {
        self.stopLock.lock()
        let stopped = self.stopped
        self.stopLock.unlock()
        if stopped { return }
        guard let buffer = output.copyNextSampleBuffer() else {
          input.markAsFinished()
          self.queue.async { self.laneFinished(generation) }
          return
        }
        if !input.append(buffer) {
          self.queue.async { self.abort(.encodingFailed) }
          return
        }
      }
    }
  }

  private func laneFinished(_ generation: Int) {
    guard !finished, generation == laneGeneration else { return }
    completedLanes += 1
    guard completedLanes == 2, let reader = reader, let writer = writer else { return }
    guard reader.status == .completed else { abort(.encodingFailed); return }
    writer.finishWriting { [weak self] in
      guard let self = self else { return }
      self.queue.async {
        guard !self.finished else { return }
        guard writer.status == .completed else { self.abort(.encodingFailed); return }
        self.validateOutput()
      }
    }
  }

  private func validateOutput() {
    do {
      let attributes = try FileManager.default.attributesOfItem(atPath: output.path)
      let size = (attributes[.size] as? NSNumber)?.intValue ?? 0
      guard size > 0 else { abort(.invalidOutput); return }
      if size > limit {
        guard attempt == 0 else { abort(.outputTooLarge); return }
        attempt += 1
        reader = nil
        writer = nil
        try FileManager.default.removeItem(at: output)
        ownsOutput = false
        try encode()
        return
      }
      let asset = AVURLAsset(url: output, options: [AVURLAssetPreferPreciseDurationAndTimingKey: true])
      load(asset, keys: ["tracks", "duration", "metadata", "availableChapterLocales"]) { [weak self] loaded in
        guard let self = self, !self.finished else { return }
        guard loaded, self.validDuration(asset.duration), asset.metadata.isEmpty, asset.availableChapterLocales.isEmpty,
              asset.tracks.count == 2 else { self.abort(.invalidOutput); return }
        let videos = asset.tracks(withMediaType: .video), audios = asset.tracks(withMediaType: .audio)
        guard videos.count == 1, audios.count == 1 else { self.abort(.invalidOutput); return }
        let video = videos[0], audio = audios[0]
        let keys = ["formatDescriptions", "metadata", "timeRange", "naturalSize", "preferredTransform", "nominalFrameRate"]
        self.load(video, keys: keys) { videoLoaded in
          self.load(audio, keys: ["formatDescriptions", "metadata", "timeRange"]) { audioLoaded in
            guard !self.finished else { return }
            guard videoLoaded, audioLoaded, self.validDuration(video.timeRange.duration), self.validDuration(audio.timeRange.duration),
                  video.metadata.isEmpty, audio.metadata.isEmpty, video.preferredTransform.isIdentity,
                  video.naturalSize == self.dimensions, abs(video.nominalFrameRate - 30) < 0.1,
                  self.codec(video) == kCMVideoCodecType_H264, self.codec(audio) == kAudioFormatMPEG4AAC,
                  let audioFormat = self.format(audio),
                  let description = CMAudioFormatDescriptionGetStreamBasicDescription(audioFormat),
                  description.pointee.mChannelsPerFrame == 1, description.pointee.mSampleRate == 44_100 else {
              self.abort(.invalidOutput); return
            }
            do { try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: self.output.path) }
            catch { self.abort(.invalidOutput); return }
            self.succeed(size: size)
          }
        }
      }
    } catch { abort(.encodingFailed) }
  }

  private func codec(_ track: AVAssetTrack) -> FourCharCode? {
    guard let format = format(track) else { return nil }
    return CMFormatDescriptionGetMediaSubType(format)
  }

  private func format(_ track: AVAssetTrack) -> CMFormatDescription? {
    // AVAssetTrack guarantees CMFormatDescription elements; Swift imports the legacy API as [Any].
    let descriptions = track.formatDescriptions as! [CMFormatDescription]
    return descriptions.count == 1 ? descriptions[0] : nil
  }

  func abort(_ error: VerificationVideoEncodingError) {
    guard !finished else { return }
    finished = true
    stopLock.lock()
    stopped = true
    stopLock.unlock()
    deadline?.cancel()
    deadline = nil
    source?.cancelLoading()
    reader?.cancelReading()
    if writer?.status == .writing || writer?.status == .unknown { writer?.cancelWriting() }
    if ownsOutput { try? FileManager.default.removeItem(at: output) }
    completion(.failure(error))
  }

  private func succeed(size: Int) {
    guard !finished else { return }
    finished = true
    deadline?.cancel()
    deadline = nil
    completion(.success(["path": output.path, "size": size]))
  }
}
