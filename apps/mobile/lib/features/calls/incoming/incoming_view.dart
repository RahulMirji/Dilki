import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/data/calls_models.dart';
import 'package:dilki_mobile/features/calls/incoming/incoming_countdown.dart';
import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Incoming calls use the same cream canvas and circular identity as outgoing and live calls.
/// Answer and Decline retain their existing callbacks and truthful pending/error states.
class IncomingView extends StatefulWidget {
  const IncomingView({
    super.key,
    required this.call,
    required this.photo,
    required this.missed,
    required this.accepting,
    required this.failed,
    required this.countdown,
    required this.onMessage,
    required this.onDecline,
    required this.onAccept,
    required this.onBackToDashboard,
    this.attention = true,
  });

  final CallSession call;

  /// The caller's photo (from the API), or null for fallback initials.
  final ImageProvider? photo;

  /// The countdown ran out (Auto-Declined).
  final bool missed;
  final bool accepting;

  /// Accept or Decline failed.
  final bool failed;

  /// The ticking countdown ([IncomingCountdown]); a slot so goldens can draw a still one.
  final Widget countdown;

  final VoidCallback onMessage;
  final VoidCallback onDecline;
  final VoidCallback onAccept;
  final VoidCallback onBackToDashboard;
  final bool attention;

  @override
  State<IncomingView> createState() => _IncomingViewState();
}

class _IncomingViewState extends State<IncomingView> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _ring = AnimationController(vsync: this, duration: const Duration(milliseconds: 2800));
  bool _responding = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMotion();
  }

  @override
  void didUpdateWidget(IncomingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.call.id != widget.call.id || (oldWidget.accepting && !widget.accepting)) _responding = false;
    _syncMotion();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncMotion();

  void _syncMotion() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    final animate =
        widget.attention &&
        !widget.missed &&
        !widget.accepting &&
        !_responding &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (animate) {
      if (!_ring.isAnimating) unawaited(_ring.repeat());
    } else {
      _ring.stop();
      _ring.value = 0;
    }
  }

  void _respond({required bool answer}) {
    if (_responding || widget.accepting || widget.missed) return;
    setState(() {
      _responding = true;
    });
    _syncMotion();
    // Physical feedback happens once on a deliberate tap, never on animation frames.
    unawaited(HapticFeedback.lightImpact());
    (answer ? widget.onAccept : widget.onDecline)();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final video = widget.call.kind == CallKind.video;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DilkiBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
              child: Text(
                l.brandName,
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.navy),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final diameter = math
                      .min(constraints.maxWidth - 48, constraints.maxHeight * .44)
                      .clamp(128.0, 320.0)
                      .toDouble();
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: math.max(0.0, constraints.maxHeight - 26)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                            decoration: BoxDecoration(
                              color: AppColors.blueTint.withValues(alpha: .72),
                              borderRadius: BorderRadius.circular(28),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.navy.withValues(alpha: .07),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                LucideIcon(
                                  video ? LucideGlyph.video : LucideGlyph.phone,
                                  size: 20,
                                  color: AppColors.blue,
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    video ? l.incomingVideoCall : l.incomingVoiceCall,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      height: 1.25,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.navy,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  widget.call.peer.name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 36,
                                    height: 1.2,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.navy,
                                  ),
                                ),
                              ),
                              if (widget.call.peer.verified) ...[
                                const SizedBox(width: 6),
                                Semantics(
                                  label: l.callVerified,
                                  child: const LucideIcon(LucideGlyph.badgeCheck, size: 22, color: AppColors.blue),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (!widget.missed)
                            Text(
                              l.incomingIsCalling,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 16, height: 1.4, color: AppColors.slate),
                            ),
                          const SizedBox(height: 18),
                          RepaintBoundary(
                            child: SizedBox.square(
                              dimension: diameter + 36,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  if (!widget.missed) Positioned.fill(child: widget.countdown),
                                  AnimatedBuilder(
                                    animation: _ring,
                                    child: CallAvatar(
                                      name: widget.call.peer.name,
                                      photo: widget.photo,
                                      diameter: diameter,
                                    ),
                                    builder: (context, child) {
                                      final pulse = math.pow(math.sin(_ring.value * math.pi), 2).toDouble();
                                      return Transform.scale(
                                        key: const Key('incoming-portrait-breath'),
                                        scale: 1 + .015 * pulse,
                                        child: child,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.missed) ...[
                            const SizedBox(height: 18),
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                l.incomingAutoDeclined,
                                style: AppText.bodyMedium,
                                color: AppColors.error,
                                align: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: FText(
                                l.incomingMissedBody,
                                style: AppText.body,
                                color: AppColors.slate,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                          if (widget.failed && !widget.missed) ...[
                            const SizedBox(height: 14),
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                l.incomingActionFailed,
                                style: AppText.body,
                                color: AppColors.error,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 18 + bottom),
              child: widget.missed
                  ? ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 320),
                      child: DilkiButton(label: l.incomingBackToDashboard, onPressed: widget.onBackToDashboard),
                    )
                  : Row(
                      key: const Key('incoming-response-dock'),
                      children: [
                        Expanded(child: _button(context, answer: false)),
                        const SizedBox(width: 12),
                        Expanded(child: _button(context, answer: true)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(BuildContext context, {required bool answer}) {
    final l = AppLocalizations.of(context);
    final enabled = !widget.accepting && !_responding;
    final label = answer ? (widget.accepting ? l.incomingAccepting : l.callControlAnswer) : l.callDecline;
    final color = answer ? AppColors.blue : AppColors.coral;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      hint: answer ? l.incomingTapToAnswer : null,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: enabled
                ? [BoxShadow(color: color.withValues(alpha: .2), blurRadius: 14, offset: const Offset(0, 5))]
                : null,
          ),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(32),
            child: InkWell(
              borderRadius: BorderRadius.circular(32),
              onTap: enabled ? () => _respond(answer: answer) : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (answer && widget.accepting)
                        const DilkiSpinner(radius: 11, color: AppColors.white)
                      else
                        LucideIcon(answer ? LucideGlyph.phone : LucideGlyph.phoneOff, size: 23, color: AppColors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.3,
                            fontWeight: FontWeight.w700,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
