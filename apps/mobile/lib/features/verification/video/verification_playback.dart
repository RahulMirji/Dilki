import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

/// Plays the recorded verification clip locally, without starting it automatically.
/// The caller supplies the rectangular frame and keeps the upload bytes in memory.
class VerificationPlayback extends StatefulWidget {
  const VerificationPlayback({super.key, required this.bytes, this.enabled = true});

  final Uint8List bytes;
  final bool enabled;

  @override
  State<VerificationPlayback> createState() => _VerificationPlaybackState();
}

class _VerificationPlaybackState extends State<VerificationPlayback> with WidgetsBindingObserver {
  _PlaybackResource? _resource;
  bool _error = false;
  bool _commandPending = false;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _load();
  }

  @override
  void didUpdateWidget(VerificationPlayback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.bytes, widget.bytes)) {
      _cancel();
      _load();
    } else if (!widget.enabled && oldWidget.enabled) {
      _pause();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _pause();
    if (mounted) setState(() {});
  }

  bool _current(_PlaybackResource resource) => mounted && identical(_resource, resource) && !resource.cancelled;

  void _load() {
    final resource = _PlaybackResource();
    _resource = resource;
    _error = false;
    _commandPending = false;
    unawaited(_prepare(resource, widget.bytes));
  }

  Future<void> _prepare(_PlaybackResource resource, Uint8List bytes) async {
    try {
      if (bytes.isEmpty) throw const FormatException('Empty verification clip');
      final root = await getTemporaryDirectory();
      if (!_current(resource)) return;
      resource.directory = await root.createTemp('verification_playback_');
      if (!_current(resource)) return;
      final file = File('${resource.directory!.path}/recording.mp4');
      await file.writeAsBytes(bytes, flush: true);
      if (!_current(resource)) return;
      final controller = VideoPlayerController.file(
        file,
        // This widget owns lifecycle handling so returning to the app never
        // automatically restarts a private clip (the plugin otherwise resumes).
        videoPlayerOptions: VideoPlayerOptions(allowBackgroundPlayback: true),
      );
      resource.controller = controller;
      final initialized = await Future.any([
        controller.initialize().then((_) => true),
        resource.cancellation.future.then((_) => false),
      ]).timeout(const Duration(seconds: 20));
      if (!initialized || !_current(resource)) return;
      // Seek while paused to show the first frame before the user presses Play.
      await controller.seekTo(Duration.zero);
      if (!_current(resource)) return;
      resource.ready = true;
      controller.addListener(_playerChanged);
      setState(() {});
    } on Exception {
      if (_current(resource)) {
        resource.cancel();
        setState(() => _error = true);
      }
    } finally {
      resource.preparationFinished = true;
      if (!_current(resource) || !resource.ready) await resource.release();
    }
  }

  void _playerChanged() {
    final resource = _resource;
    if (resource == null || !_current(resource)) return;
    if (resource.controller!.value.hasError) {
      _fail(resource);
    } else {
      setState(() {});
    }
  }

  void _fail(_PlaybackResource resource) {
    if (!_current(resource)) return;
    _cancel();
    setState(() => _error = true);
  }

  // Serialize player commands with cleanup. A pending seek/play may finish after
  // upload, navigation or a bytes replacement, but can never start a stale clip.
  Future<void> _command(_PlaybackResource resource, Future<void> Function(VideoPlayerController) action) {
    final previous = resource.pending;
    final next = () async {
      await previous;
      if (!_current(resource) || !resource.ready) return;
      try {
        await action(resource.controller!);
      } on Exception {
        _fail(resource);
      }
    }();
    resource.pending = next;
    return next;
  }

  void _pause() {
    final resource = _resource;
    if (resource == null) return;
    unawaited(_command(resource, (controller) => controller.pause()));
  }

  Future<void> _toggle() async {
    final resource = _resource;
    if (resource == null || !_current(resource) || !widget.enabled || !_foreground || _commandPending) return;
    setState(() => _commandPending = true);
    await _command(resource, (controller) async {
      if (controller.value.isPlaying) {
        await controller.pause();
      } else {
        if (controller.value.isCompleted || controller.value.position >= controller.value.duration) {
          await controller.seekTo(Duration.zero);
        }
        if (!_current(resource) || !widget.enabled || !_foreground) return;
        await controller.play();
      }
    });
    if (_current(resource)) setState(() => _commandPending = false);
  }

  void _cancel() {
    final resource = _resource;
    if (resource == null) return;
    resource.cancel();
    resource.controller?.removeListener(_playerChanged);
    if (resource.preparationFinished) unawaited(resource.release());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancel();
    super.dispose();
  }

  static String _clock(Duration duration) {
    final seconds = duration.inSeconds;
    return '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final resource = _resource;
    final controller = resource?.controller;
    final ready = resource?.ready == true && !_error;
    final value = ready ? controller!.value : null;
    final playing = value?.isPlaying == true;
    final enabled = ready && widget.enabled && _foreground && !_commandPending;
    final label = playing ? l.verifyVideoPause : l.verifyVideoPlay;
    return ColoredBox(
      color: AppColors.navy,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (ready)
            Center(
              child: AspectRatio(
                aspectRatio: value!.aspectRatio,
                child: ExcludeSemantics(child: VideoPlayer(controller!)),
              ),
            ),
          if (!ready)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Semantics(
                  liveRegion: true,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!_error) ...[const DilkiSpinner(color: AppColors.white), const SizedBox(height: 12)],
                        FText(
                          _error ? l.verifyVideoPlaybackError : l.verifyVideoPreparingPlayback,
                          style: AppText.body,
                          color: AppColors.white,
                          align: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (ready) ...[
            Center(
              child: Semantics(
                button: true,
                enabled: enabled,
                label: label,
                onTap: enabled ? () => unawaited(_toggle()) : null,
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: enabled ? () => unawaited(_toggle()) : null,
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.white.withValues(alpha: enabled ? 0.95 : 0.6),
                    ),
                    child: Center(
                      child: LucideIcon(playing ? LucideGlyph.pause : LucideGlyph.play, color: AppColors.navy),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 12,
              right: 12,
              bottom: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.75),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: FText(
                          '${_clock(value!.position)} / ${_clock(value.duration)}',
                          style: AppText.caption,
                          color: AppColors.white,
                          maxLines: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: SizedBox(
                          height: 4,
                          child: ColoredBox(
                            color: AppColors.white.withValues(alpha: 0.3),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: value.duration.inMilliseconds == 0
                                    ? 0
                                    : (value.position.inMilliseconds / value.duration.inMilliseconds).clamp(0, 1),
                                child: const ColoredBox(color: AppColors.blue),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlaybackResource {
  Directory? directory;
  VideoPlayerController? controller;
  final cancellation = Completer<void>();
  Future<void> pending = Future<void>.value();
  Future<void>? _release;
  bool ready = false;
  bool preparationFinished = false;

  bool get cancelled => cancellation.isCompleted;

  void cancel() {
    if (!cancelled) cancellation.complete();
  }

  Future<void> release() => _release ??= _dispose();

  Future<void> _dispose() async {
    try {
      await pending;
      final player = controller;
      if (player != null) {
        final disposing = player.dispose();
        if (!player.value.isInitialized && !player.value.hasError) {
          // video_player 2.11.1 awaits its creation completer forever if native
          // creation fails or never returns. Bound incomplete initialization
          // so cancellation cannot retain a private clip. Established players
          // still finish normal disposal before their file is removed.
          await disposing.timeout(const Duration(seconds: 1));
        } else {
          await disposing;
        }
      }
    } on Exception {
      // Cleanup is best effort when the native player has already failed.
    } finally {
      try {
        await directory?.delete(recursive: true);
      } on FileSystemException {
        // The OS may have already evicted this app-private temporary directory.
      }
    }
  }
}
