import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/spin/data/spin_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

final _scrim = AppColors.navy.withValues(alpha: 0.64);

/// The congratulations popup after a spin: two party poppers burst confetti from the bottom
/// corners while the card pops in with the discount won. "Recharge now" closes it and runs
/// [onRecharge]; "Later" only closes it.
Future<void> showSpinCongrats(BuildContext context, {required SpinPrize prize, required VoidCallback onRecharge}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: AppColors.navy.withValues(alpha: 0),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (context, _, _) => SpinCongrats(
      prize: prize,
      onRecharge: () {
        Navigator.of(context).pop();
        onRecharge();
      },
      onClose: () => Navigator.of(context).pop(),
    ),
    transitionBuilder: (context, animation, _, child) => FadeTransition(opacity: animation, child: child),
  );
}

class SpinCongrats extends StatefulWidget {
  const SpinCongrats({super.key, required this.prize, required this.onRecharge, required this.onClose});

  final SpinPrize prize;
  final VoidCallback onRecharge;
  final VoidCallback onClose;

  @override
  State<SpinCongrats> createState() => _SpinCongratsState();
}

class _SpinCongratsState extends State<SpinCongrats> with SingleTickerProviderStateMixin {
  late final _burst = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final List<_Piece> _pieces = _Piece.burst(math.Random(widget.prize.id.hashCode));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_burst.isAnimating && _burst.value == 0) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _burst.value = 1;
      } else {
        unawaited(_burst.forward());
      }
    }
  }

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  static const _percent = FStyle(size: 56, weight: FontWeight.w700, lineHeight: 64, letterSpacing: -1.2);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final prize = widget.prize;
    final expires = prize.expiresAt;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final until = expires == null ? null : DateFormat.MMMd(locale).add_jm().format(expires.toLocal());
    // The card pops in over the first 30% of the burst.
    final pop = CurvedAnimation(
      parent: _burst,
      curve: const Interval(0, 0.3, curve: Curves.easeOutBack),
    );

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                child: ColoredBox(color: _scrim),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 340,
                  maxHeight: MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical - 64,
                ),
                child: SingleChildScrollView(
                  child: ScaleTransition(
                    scale: Tween(begin: 0.6, end: 1.0).animate(pop),
                    child: Semantics(
                      scopesRoute: true,
                      namesRoute: true,
                      explicitChildNodes: true,
                      liveRegion: true,
                      label: l.spinCongratsTitle,
                      child: CustomPaint(
                        painter: const _CardPainter(),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Center(child: _PopperBadge()),
                              const SizedBox(height: 12),
                              Semantics(
                                header: true,
                                child: FText(
                                  l.spinCongratsTitle,
                                  style: AppText.h2,
                                  align: TextAlign.center,
                                  maxLines: 1,
                                ),
                              ),
                              const SizedBox(height: 4),
                              FText(l.spinCongratsBody, style: AppText.body, align: TextAlign.center, maxLines: 2),
                              const SizedBox(height: 12),
                              FText(
                                l.spinSegment(prize.discountPercent),
                                style: _percent,
                                color: AppColors.coral,
                                align: TextAlign.center,
                                maxLines: 1,
                              ),
                              FText(
                                until == null ? l.spinCongratsNext : l.spinCongratsUntil(until),
                                style: AppText.notice,
                                align: TextAlign.center,
                                maxLines: 2,
                              ),
                              const SizedBox(height: 20),
                              if (prize.maxDiscountPaise > 0) ...[
                                FText(
                                  l.promoTerms(
                                    rupeeAmount(prize.maxDiscountPaise),
                                    rupeeAmount(prize.minRechargePaise),
                                  ),
                                  style: AppText.caption,
                                  align: TextAlign.center,
                                ),
                                const SizedBox(height: 10),
                              ],
                              DilkiButton(label: l.spinCongratsRecharge, onPressed: widget.onRecharge),
                              const SizedBox(height: 4),
                              DilkiButton(
                                label: l.spinCongratsLater,
                                kind: DilkiButtonKind.ghost,
                                height: 44,
                                onPressed: widget.onClose,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Confetti over everything; taps go through.
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _burst,
                  builder: (context, _) => CustomPaint(painter: _ConfettiPainter(_pieces, _burst.value)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The party popper in a Cream circle at the top of the card: a cone with streamers.
class _PopperBadge extends StatelessWidget {
  const _PopperBadge();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox.square(
      dimension: 72,
      child: DecoratedBox(
        decoration: BoxDecoration(color: AppColors.cream, shape: BoxShape.circle),
        child: CustomPaint(painter: _PopperPainter()),
      ),
    ),
  );
}

class _PopperPainter extends CustomPainter {
  const _PopperPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 72;
    canvas.scale(s);
    // The cone, pointing down-left.
    final cone = Path()
      ..moveTo(18, 56)
      ..lineTo(30, 28)
      ..lineTo(46, 44)
      ..close();
    canvas.drawPath(cone, Paint()..color = AppColors.coral);
    for (final t in [0.35, 0.65]) {
      canvas.drawLine(
        Offset(18 + (30 - 18) * t, 56 + (28 - 56) * t),
        Offset(18 + (46 - 18) * t, 56 + (44 - 56) * t),
        Paint()
          ..color = AppColors.white
          ..strokeWidth = 2.5,
      );
    }
    canvas.drawLine(
      const Offset(30, 28),
      const Offset(46, 44),
      Paint()
        ..color = AppColors.warning
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    // Streamers and dots out of the mouth.
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(40, 30)
        ..quadraticBezierTo(44, 18, 52, 20),
      stroke..color = AppColors.blue,
    );
    canvas.drawPath(
      Path()
        ..moveTo(44, 36)
        ..quadraticBezierTo(54, 32, 58, 40),
      stroke..color = AppColors.success,
    );
    canvas.drawCircle(const Offset(34, 18), 3, Paint()..color = AppColors.warning);
    canvas.drawCircle(const Offset(58, 28), 2.5, Paint()..color = AppColors.coral);
    canvas.drawCircle(const Offset(50, 50), 2.5, Paint()..color = AppColors.blue);
  }

  @override
  bool shouldRepaint(_PopperPainter old) => false;
}

class _CardPainter extends CustomPainter {
  const _CardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, 28);
    paintSvgShadow(canvas, rr, AppShadows.large);
    canvas.drawRRect(rr, Paint()..color = AppColors.creamSurface);
    canvas.drawRRect(
      rr.deflate(1.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.cream,
    );
  }

  @override
  bool shouldRepaint(_CardPainter old) => false;
}

const _confettiColors = [AppColors.blue, AppColors.coral, AppColors.warning, AppColors.success, AppColors.cream];

/// One piece of confetti, shot from a bottom corner: launch angle and speed (screen shares per
/// second), spin, size and shape.
class _Piece {
  const _Piece({
    required this.fromLeft,
    required this.angle,
    required this.speed,
    required this.spin,
    required this.size,
    required this.color,
    required this.round,
    required this.delay,
  });

  final bool fromLeft;
  final double angle;
  final double speed;
  final double spin;
  final double size;
  final Color color;
  final bool round;

  /// Share of the burst before this piece leaves the popper.
  final double delay;

  static List<_Piece> burst(math.Random r) => [
    for (var i = 0; i < 90; i++)
      _Piece(
        fromLeft: i.isEven,
        // Up and inward: 55 to 85 degrees above the horizon.
        angle: (55 + r.nextDouble() * 30) * math.pi / 180,
        speed: 1.1 + r.nextDouble() * 0.6,
        spin: (r.nextDouble() - 0.5) * 16,
        size: 6 + r.nextDouble() * 6,
        color: _confettiColors[i % _confettiColors.length],
        round: i % 3 == 0,
        delay: r.nextDouble() * 0.12,
      ),
  ];
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.pieces, this.t);

  final List<_Piece> pieces;
  final double t;

  static const _gravity = 2.2;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final seconds = 2.6;
    for (final p in pieces) {
      final local = (t - p.delay) / (1 - p.delay);
      if (local <= 0) continue;
      final s = local * seconds * 0.55;
      final vx = math.cos(p.angle) * p.speed * (p.fromLeft ? 1 : -1);
      final vy = -math.sin(p.angle) * p.speed;
      final x = (p.fromLeft ? 0.02 : 0.98) + vx * s * 0.55;
      final y = 0.98 + vy * s + _gravity * s * s / 2;
      final fade = local > 0.75 ? (1 - local) / 0.25 : 1.0;
      final paint = Paint()..color = p.color.withValues(alpha: fade.clamp(0, 1));
      canvas.save();
      canvas.translate(x * size.width, y * size.height);
      canvas.rotate(p.spin * s);
      if (p.round) {
        canvas.drawCircle(Offset.zero, p.size / 2.4, paint);
      } else {
        // A paper strip that flutters (its width follows the spin).
        final flutter = math.cos(p.spin * s * 2).abs() * 0.7 + 0.3;
        canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: p.size * flutter, height: p.size * 0.45), paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
