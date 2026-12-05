import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

Future<void> showPaymentCelebration(BuildContext context, PaymentOrder order) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: AppLocalizations.of(context).paymentContinue,
  barrierColor: AppColors.scrim,
  transitionDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 240),
  transitionBuilder: (context, animation, _, child) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween(begin: 0.94, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
  ),
  pageBuilder: (context, _, _) => PaymentCelebration(order: order, onContinue: () => Navigator.of(context).pop()),
);

/// Shown only after authoritative credit. Confetti finishes once and respects reduced motion.
class PaymentCelebration extends StatelessWidget {
  const PaymentCelebration({super.key, required this.order, required this.onContinue});
  final PaymentOrder order;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 350),
                  child: Glass(
                    radius: 32,
                    opacity: 0.96,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SuccessMark(size: 96),
                          const SizedBox(height: 24),
                          FText(l.paymentCongratulations, style: AppText.h2, align: TextAlign.center),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const LucideIcon(LucideGlyph.gem, size: 23, color: AppColors.blue),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FText(
                                  l.paymentAmountAdded(
                                    diamondAmount(order.diamonds, denomination: order.subunitsPerDiamond),
                                  ),
                                  style: AppText.h3,
                                  align: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          FText(l.paymentCelebrationBody, style: AppText.body, align: TextAlign.center),
                          const SizedBox(height: 28),
                          DilkiButton(label: l.paymentCelebrationAction, onPressed: onContinue),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned.fill(child: IgnorePointer(child: _Confetti())),
        ],
      ),
    );
  }
}

class _Confetti extends StatefulWidget {
  const _Confetti();
  @override
  State<_Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<_Confetti> with SingleTickerProviderStateMixin {
  late final _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));
  bool _started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _burst.value = 1;
    } else if (!_started) {
      _started = true;
      unawaited(_burst.forward());
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(painter: _ConfettiPainter(_burst)));
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.burst) : super(repaint: burst);
  final Animation<double> burst;
  static const colors = [AppColors.blue, AppColors.coral, AppColors.warning, AppColors.success, AppColors.white];
  @override
  void paint(Canvas canvas, Size size) {
    final t = burst.value;
    if (t <= 0 || t >= 1) return;
    for (var i = 0; i < 44; i++) {
      final side = i.isEven ? 1.0 : -1.0;
      final speed = 0.3 + (i % 9) * 0.065;
      final x = size.width / 2 + side * (24 + size.width * speed * t);
      final y = size.height * 0.44 - size.height * (0.38 + (i % 7) * 0.05) * t + size.height * 0.6 * t * t;
      final paint = Paint()..color = colors[i % colors.length].withValues(alpha: (1 - t).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate((i * 0.7 + t * math.pi * 3) * side);
      if (i % 3 == 0) {
        canvas.drawCircle(Offset.zero, 3, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(const Rect.fromLTWH(-3, -6, 6, 12), const Radius.circular(1.5)),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.burst != burst;
}
