import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/calls/widgets/call_button.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

// Switching a voice call to video (PRD 20.1 and 18.1). There are no design frames for these
// states yet; they reuse the frames' parts: the frosted pill and card (`glass()`), the round call
// controls (`call_btn()`), the Gem and the 15/600 and 14/500 lines of 20.

const _pillLabel = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
const _title = FStyle(size: 15, weight: FontWeight.w600, lineHeight: 22);
const _line = FStyle(size: 14, weight: FontWeight.w500, lineHeight: 20, color: AppColors.slate);

/// 20 Request Video (the caller of a voice call): a 40 px frosted pill with the video glyph.
/// [onPressed] null dims it (a request is waiting, or the 60 s after a decline); [label] says why.
class RequestVideoPill extends StatelessWidget {
  const RequestVideoPill({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  static const double height = 40;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = enabled ? AppColors.navy : AppColors.disabledText;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox(
          height: height,
          child: Glass(
            radius: height / 2,
            child: Padding(
              padding: const EdgeInsets.only(left: 14, right: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: LucideIcon(LucideGlyph.video, size: 20, color: enabled ? AppColors.blue : color),
                  ),
                  const SizedBox(width: 8),
                  BaselineBox(
                    baseline: 25,
                    style: _pillLabel,
                    child: FText(label, style: _pillLabel, color: color, maxLines: 1),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 20.1 (the caller): the request waits for the host. A frosted card above the controls with the
/// 15 s ring around the video glyph, "Asking [name] to switch to video…", the video rate, the
/// note that voice billing goes on until the host accepts, and Cancel request.
class VideoAskCard extends StatelessWidget {
  const VideoAskCard({
    super.key,
    required this.name,
    required this.videoRate,
    required this.deadline,
    required this.total,
    required this.onCancel,
  });

  final String name;
  final int videoRate;

  /// When the host's time runs out; null while the request is being sent (a spinner).
  final DateTime? deadline;
  final Duration total;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final deadline = this.deadline;
    return Semantics(
      container: true,
      liveRegion: true,
      explicitChildNodes: true,
      // Nearly opaque: the waveform runs behind the card.
      child: Glass(
        radius: 24,
        opacity: 0.94,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SizedBox.square(
                    dimension: 56,
                    child: deadline == null
                        ? const Center(child: FrnduSpinner(color: AppColors.blue, radius: 12))
                        : VideoRing(deadline: deadline, total: total, diameter: 56),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FText(l.videoAskTitle(name), style: _title, maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        _RateLine(text: l.videoRate(videoRate)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FText(l.videoAskBilling(name), style: AppText.caption, maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              FrnduButton(label: l.videoAskCancel, kind: FrnduButtonKind.ghost, height: 44, onPressed: onCancel),
            ],
          ),
        ),
      ),
    );
  }
}

/// 18.1 (the host): the caller asks to switch to video. A frosted card over the voice call on a
/// Navy scrim: the 15 s ring with the seconds left, "[name] wants to switch to video", the video
/// rate and the host's estimated net per minute, then Decline (red) and Accept. There is no way
/// to dismiss it without answering; when the time runs out it is a decline.
///
/// [cameraBlocked]: Accept found the camera not allowed; the card asks for it in the system
/// settings ([onOpenSettings]) and the countdown goes on.
class VideoOfferModal extends StatelessWidget {
  const VideoOfferModal({
    super.key,
    required this.name,
    required this.videoRate,
    required this.netPerMinute,
    required this.deadline,
    required this.total,
    required this.answering,
    required this.cameraBlocked,
    required this.onAccept,
    required this.onDecline,
    required this.onOpenSettings,
  });

  final String name;
  final int videoRate;

  /// The host's estimated net earnings per minute of video; null hides the line.
  final int? netPerMinute;
  final DateTime deadline;
  final Duration total;
  final bool answering;
  final bool cameraBlocked;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final net = netPerMinute;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Taps on the scrim do nothing: the request is answered, not dismissed.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: ColoredBox(color: AppColors.navy.withValues(alpha: 0.32)),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 342),
              child: Semantics(
                container: true,
                liveRegion: true,
                scopesRoute: true,
                namesRoute: true,
                explicitChildNodes: true,
                label: l.videoOfferTitle(name),
                // Nearly opaque: the photo, name and timer of 20 are behind it.
                child: Glass(
                  radius: 24,
                  opacity: 0.96,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: VideoRing(deadline: deadline, total: total, diameter: 72, showSeconds: true),
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          header: true,
                          child: FText(l.videoOfferTitle(name), style: AppText.h4, align: TextAlign.center),
                        ),
                        const SizedBox(height: 8),
                        Center(child: _RateLine(text: l.videoRate(videoRate))),
                        if (net != null) ...[
                          const SizedBox(height: 2),
                          FText(
                            l.videoOfferEarn(net),
                            style: _line,
                            color: AppColors.success,
                            align: TextAlign.center,
                            maxLines: 1,
                          ),
                        ],
                        if (cameraBlocked) ...[
                          const SizedBox(height: 12),
                          FText(l.videoOfferCameraBody, style: AppText.body, align: TextAlign.center),
                          const SizedBox(height: 12),
                          FrnduButton(label: l.videoOfferOpenSettings, onPressed: onOpenSettings),
                          const SizedBox(height: 4),
                          FrnduButton(
                            label: l.videoOfferDecline,
                            kind: FrnduButtonKind.ghost,
                            height: 44,
                            onPressed: onDecline,
                          ),
                        ] else ...[
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              CallButton(
                                glyph: LucideGlyph.x,
                                label: l.videoOfferDecline,
                                kind: CallButtonKind.end,
                                labelColor: AppColors.navy,
                                onPressed: answering ? null : onDecline,
                              ),
                              CallButton(
                                glyph: LucideGlyph.video,
                                label: l.videoOfferAccept,
                                kind: CallButtonKind.accept,
                                labelColor: AppColors.navy,
                                loading: answering,
                                onPressed: onAccept,
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The Gem and a rate line ("Video: 80/min").
class _RateLine extends StatelessWidget {
  const _RateLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const LucideIcon(LucideGlyph.gem, size: 16, color: AppColors.blue),
        const SizedBox(width: 4),
        Flexible(
          child: FText(text, style: _line, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }
}

/// The 15 s ring of 20.1 and 18.1: a Blue arc that empties toward [deadline] (Coral from 5 s
/// down) around the video glyph, or around the seconds left when [showSeconds]. Ticks on its
/// own, in its own [RepaintBoundary], so the call screen does not rebuild for it.
class VideoRing extends ConsumerStatefulWidget {
  const VideoRing({
    super.key,
    required this.deadline,
    required this.total,
    required this.diameter,
    this.showSeconds = false,
  });

  final DateTime deadline;
  final Duration total;
  final double diameter;
  final bool showSeconds;

  @override
  ConsumerState<VideoRing> createState() => _VideoRingState();
}

class _VideoRingState extends ConsumerState<VideoRing> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static const _seconds = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    final leftMs = widget.deadline.difference(now).inMilliseconds;
    final totalMs = widget.total.inMilliseconds;
    final frac = totalMs <= 0 ? 0.0 : (leftMs / totalMs).clamp(0.0, 1.0);
    final secs = leftMs <= 0 ? 0 : (leftMs / 1000).ceil();
    final urgent = secs <= 5;
    final color = urgent ? AppColors.coral : AppColors.blue;
    return Semantics(
      label: l.videoSecondsLeft(secs),
      excludeSemantics: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: widget.diameter,
          child: CustomPaint(
            painter: _RingPainter(frac: frac, color: color),
            child: Center(
              child: widget.showSeconds
                  ? FText('$secs', style: _seconds, color: color, maxLines: 1)
                  : LucideIcon(LucideGlyph.video, size: widget.diameter * 0.4, color: color),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.frac, required this.color});

  final double frac;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = AppColors.blue.withValues(alpha: 0.16),
    );
    if (frac <= 0) return;
    canvas.drawArc(
      rect,
      -math.pi / 2,
      2 * math.pi * frac,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.frac != frac || old.color != color;
}
