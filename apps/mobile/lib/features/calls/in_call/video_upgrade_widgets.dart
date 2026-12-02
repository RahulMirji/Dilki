import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Voice stays connected while a video request is pending. These surfaces never
// imply that a local camera preview exists; the video integration owns that later.

const _pillLabel = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
const _line = FStyle(size: 14, weight: FontWeight.w500, lineHeight: 20, color: AppColors.slate);

/// A compact video request action with a full 48 dp touch target.
/// A null [onPressed] keeps the disabled reason visible in [label].
class RequestVideoPill extends StatelessWidget {
  const RequestVideoPill({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  static const double height = 48;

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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: height),
          child: Glass(
            radius: 24,
            opacity: 0.9,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LucideIcon(LucideGlyph.video, size: 20, color: enabled ? AppColors.blue : color),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FText(label, style: _pillLabel, color: color),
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

/// The caller's pending request. Voice remains connected and Cancel only cancels
/// the request. A null [deadline] represents the server request being sent.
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
  final int? videoRate;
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
      child: Glass(
        radius: 28,
        opacity: 0.97,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                fit: FlexFit.loose,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          SizedBox.square(
                            dimension: 48,
                            child: deadline == null
                                ? const Center(child: DilkiSpinner(color: AppColors.blue, radius: 12))
                                : VideoRing(deadline: deadline, total: total, diameter: 48),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: FText(l.videoAskTitle(name), style: AppText.bodyMedium, color: AppColors.navy),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      FText(l.callVoiceContinues, style: AppText.body, color: AppColors.navy),
                      const SizedBox(height: 8),
                      if (videoRate != null) _RateLine(text: l.videoRate(videoRate!)),
                      const SizedBox(height: 6),
                      if (videoRate != null)
                        FText(l.videoAskBilling(name), style: AppText.caption, color: AppColors.slate),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              DilkiButton(label: l.videoAskCancel, kind: DilkiButtonKind.secondary, onPressed: onCancel),
            ],
          ),
        ),
      ),
    );
  }
}

/// The host's video request sheet. Answering or timing out affects the request,
/// not the ongoing voice call. A blocked camera exposes Settings and Keep voice.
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
  final int? videoRate;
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
    final size = MediaQuery.sizeOf(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Stack(
      fit: StackFit.expand,
      children: [
        // An explicit response is required; tapping the scrim cannot end voice.
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: ColoredBox(color: AppColors.navy.withValues(alpha: 0.22)),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 24, 12, 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: 520, maxHeight: size.height * 0.84),
              child: Semantics(
                container: true,
                liveRegion: true,
                scopesRoute: true,
                namesRoute: true,
                explicitChildNodes: true,
                label: l.videoOfferTitle(name),
                child: Glass(
                  radius: 28,
                  opacity: 0.98,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottom),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 36,
                            height: 4,
                            decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            VideoRing(deadline: deadline, total: total, diameter: 56, showSeconds: true),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Semantics(
                                header: true,
                                child: FText(l.videoOfferTitle(name), style: AppText.h4, color: AppColors.navy),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FText(l.callVoiceContinues, style: AppText.body, color: AppColors.navy),
                        const SizedBox(height: 12),
                        if (videoRate != null) _RateLine(text: l.videoRate(videoRate!)),
                        if (net != null) ...[
                          const SizedBox(height: 6),
                          FText(l.videoOfferEarn(net), style: _line, color: AppColors.slate),
                        ],
                        if (cameraBlocked) ...[
                          const SizedBox(height: 16),
                          FText(l.videoOfferCameraBody, style: AppText.body, color: AppColors.navy),
                        ],
                        const SizedBox(height: 24),
                        // Full-width labels survive translations and larger text sizes.
                        DilkiButton(
                          label: cameraBlocked ? l.videoOfferOpenSettings : l.callAcceptVideo,
                          iconLeft: cameraBlocked ? LucideGlyph.settings : LucideGlyph.video,
                          loading: answering,
                          onPressed: answering
                              ? null
                              : cameraBlocked
                              ? onOpenSettings
                              : onAccept,
                        ),
                        const SizedBox(height: 12),
                        DilkiButton(
                          label: l.callKeepVoice,
                          kind: DilkiButtonKind.secondary,
                          onPressed: answering ? null : onDecline,
                        ),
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
