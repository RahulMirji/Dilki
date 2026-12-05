import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/success_mark.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Lightweight wallet artwork and a live confirmation ring; no extra bitmap or SDK.
class PaymentProgressHero extends StatefulWidget {
  const PaymentProgressHero({super.key});

  @override
  State<PaymentProgressHero> createState() => _PaymentProgressHeroState();
}

class _PaymentProgressHeroState extends State<PaymentProgressHero> with SingleTickerProviderStateMixin {
  late final _turn = AnimationController(vsync: this, duration: const Duration(seconds: 2));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _turn.stop();
    } else if (!_turn.isAnimating) {
      unawaited(_turn.repeat());
    }
  }

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: 176,
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.blueTint),
            ),
          ),
          Positioned.fill(child: CustomPaint(painter: _PaymentRing(_turn))),
          Transform.rotate(
            angle: -0.21,
            child: SizedBox(
              width: 112,
              height: 92,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    width: 100,
                    height: 74,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.blueTint, AppColors.blue],
                        ),
                        border: Border.all(color: AppColors.white.withValues(alpha: 0.8), width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.blue.withValues(alpha: 0.2),
                            blurRadius: 18,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    top: 21,
                    right: -4,
                    bottom: -2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [AppColors.white.withValues(alpha: 0.95), AppColors.blue.withValues(alpha: 0.72)],
                        ),
                        border: Border.all(color: AppColors.white, width: 1.4),
                      ),
                      child: const Center(
                        child: LucideIcon(LucideGlyph.gem, size: 40, color: AppColors.white, strokeWidth: 2.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _PaymentRing extends CustomPainter {
  _PaymentRing(this.turn) : super(repaint: turn);
  final Animation<double> turn;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(17);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawOval(ring, paint..color = AppColors.blue.withValues(alpha: 0.22));
    canvas.drawArc(ring, -math.pi / 2 + turn.value * math.pi * 2, math.pi * 0.72, false, paint..color = AppColors.blue);
  }

  @override
  bool shouldRepaint(_PaymentRing old) => old.turn != turn;
}

class PaymentProgressSteps extends StatelessWidget {
  const PaymentProgressSteps({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    return Glass(
      radius: 24,
      opacity: 0.78,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            _step(
              l.paymentInitiatedTitle,
              l.paymentInitiatedBody,
              const SuccessMark(size: 28, animate: false),
              connector: true,
            ),
            _step(
              l.paymentBankTitle,
              l.paymentBankBody,
              reduced
                  ? const LucideIcon(LucideGlyph.clock, color: AppColors.blue, size: 28)
                  : const DilkiSpinner(color: AppColors.blue, radius: 12),
              connector: true,
            ),
            _step(
              l.paymentCreditTitle,
              l.paymentCreditBody,
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.disabledText, width: 2.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _step(String title, String body, Widget indicator, {bool connector = false}) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 30,
          child: Column(
            children: [
              SizedBox.square(dimension: 30, child: Center(child: indicator)),
              if (connector)
                Expanded(
                  child: Center(child: Container(width: 2, color: AppColors.border)),
                ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: connector ? 22 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FText(title, style: AppText.bodyMedium),
                const SizedBox(height: 4),
                FText(body, style: AppText.notice),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
