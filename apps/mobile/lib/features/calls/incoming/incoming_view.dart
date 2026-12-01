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
    required this.recharged,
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

  /// The caller's recharge badge text ("Recharged 5,000+"), or null to hide it.
  final String? recharged;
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
  bool _pressed = false;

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
      _pressed = false;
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
    final badge = widget.recharged;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DilkiBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 4),
              child: Column(
                children: [
                  Text(
                    l.brandName,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.navy),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(24)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        LucideIcon(video ? LucideGlyph.video : LucideGlyph.phone, size: 18, color: AppColors.blue),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            video ? l.incomingVideoCall : l.incomingVoiceCall,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.3,
                              fontWeight: FontWeight.w600,
                              color: AppColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final diameter = constraints.maxHeight < 360
                      ? 128.0
                      : constraints.maxHeight < 460
                      ? 160.0
                      : 200.0;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: (constraints.maxHeight - 32).clamp(0.0, double.infinity)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  widget.call.peer.name,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 32,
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
                          const SizedBox(height: 20),
                          RepaintBoundary(
                            child: AnimatedBuilder(
                              animation: _ring,
                              child: CallAvatar(name: widget.call.peer.name, photo: widget.photo, diameter: diameter),
                              builder: (context, child) {
                                final pulse = math.pow(math.sin(_ring.value * math.pi), 2).toDouble();
                                return SizedBox.square(
                                  dimension: diameter + 44,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Transform.scale(
                                        scale: 1 + .025 * pulse,
                                        child: Container(
                                          width: diameter + 40,
                                          height: diameter + 40,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: AppColors.blue.withValues(alpha: .06 + .025 * pulse),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: diameter + 20,
                                        height: diameter + 20,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: AppColors.blue.withValues(alpha: .11),
                                        ),
                                      ),
                                      child!,
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          if (widget.missed || widget.accepting) ...[
                            const SizedBox(height: 24),
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                widget.missed ? l.incomingAutoDeclined : l.incomingAccepting,
                                style: AppText.bodyMedium,
                                color: widget.missed ? AppColors.error : AppColors.blue,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                          if (badge != null) ...[
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.white.withValues(alpha: 0.76),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: FText(
                                badge,
                                style: AppText.caption,
                                color: AppColors.slate,
                                align: TextAlign.center,
                              ),
                            ),
                          ],
                          if (widget.missed) ...[
                            const SizedBox(height: 16),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 320),
                              child: FText(
                                l.incomingMissedBody,
                                style: AppText.body,
                                color: AppColors.slate,
                                align: TextAlign.center,
                              ),
                            ),
                          ] else ...[
                            const SizedBox(height: 28),
                            // The supplied countdown retains its deadline and announcements.
                            Center(child: widget.countdown),
                          ],
                          if (widget.failed && !widget.missed) ...[
                            const SizedBox(height: 20),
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
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20, 22, 20, 24 + bottom),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(40)),
              ),
              child: widget.missed
                  ? DilkiButton(label: l.incomingBackToDashboard, onPressed: widget.onBackToDashboard)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.accepting ? l.incomingAccepting : l.incomingOneTap,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, height: 1.4, color: AppColors.slate),
                        ),
                        const SizedBox(height: 18),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final decline = _button(context, answer: false);
                            final answer = RepaintBoundary(
                              child: AnimatedBuilder(
                                animation: _ring,
                                builder: (context, _) {
                                  final phase = (_ring.value / .26).clamp(0.0, 1.0);
                                  final wiggle = math.sin(phase * math.pi * 8) * math.sin(phase * math.pi);
                                  final pulse = math.pow(math.sin(_ring.value * math.pi), 2).toDouble();
                                  return Transform.translate(
                                    key: const Key('incoming-answer-wiggle'),
                                    offset: Offset(wiggle * 1.5, 0),
                                    child: Transform.scale(
                                      key: const Key('incoming-answer-pulse'),
                                      scale: _pressed ? .97 : 1 + .018 * pulse,
                                      child: _button(context, answer: true, rotation: wiggle * .13, pulse: pulse),
                                    ),
                                  );
                                },
                              ),
                            );
                            if (constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(16) > 20) {
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [answer, const SizedBox(height: 12), decline],
                              );
                            }
                            return Row(
                              children: [
                                Expanded(flex: 4, child: decline),
                                const SizedBox(width: 12),
                                Expanded(flex: 5, child: answer),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(BuildContext context, {required bool answer, double rotation = 0, double pulse = 0}) {
    final l = AppLocalizations.of(context);
    final enabled = !widget.accepting && !_responding;
    return Semantics(
      button: true,
      enabled: enabled,
      label: answer ? l.callControlAnswer : l.callDecline,
      hint: answer ? l.incomingTapToAnswer : null,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: answer && enabled
                ? [
                    BoxShadow(
                      color: AppColors.blue.withValues(alpha: .20 + .10 * pulse),
                      blurRadius: 14 + 6 * pulse,
                      spreadRadius: pulse * 2,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: answer ? AppColors.blue : AppColors.coral,
            borderRadius: BorderRadius.circular(32),
            child: InkWell(
              borderRadius: BorderRadius.circular(32),
              onTap: enabled ? () => _respond(answer: answer) : null,
              onTapDown: enabled && answer ? (_) => setState(() => _pressed = true) : null,
              onTapCancel: answer ? () => setState(() => _pressed = false) : null,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (answer && widget.accepting)
                        const DilkiSpinner(radius: 11, color: AppColors.white)
                      else
                        Transform.rotate(
                          angle: answer ? rotation : 0,
                          child: LucideIcon(
                            answer ? LucideGlyph.phone : LucideGlyph.phoneOff,
                            size: 23,
                            color: AppColors.white,
                          ),
                        ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          answer ? (widget.accepting ? l.incomingAccepting : l.incomingTapToAnswer) : l.callDecline,
                          textAlign: TextAlign.center,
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
