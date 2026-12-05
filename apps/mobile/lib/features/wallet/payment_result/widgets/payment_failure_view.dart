import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/payment_result_colors.dart';
import 'package:dilki_mobile/features/wallet/payment_result/data/payment_order_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/payment_result_art.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The owner's failure reference, with live text and the existing navigation-owned blur.
/// Content and actions share a scroll view so large type never hides a recovery control.
class PaymentFailureView extends StatelessWidget {
  const PaymentFailureView({
    super.key,
    required this.order,
    required this.onBack,
    required this.onTryAgain,
    required this.onChooseAnotherBundle,
    this.onContactSupport,
  });

  final PaymentOrder order;
  final VoidCallback onBack, onTryAgain, onChooseAnotherBundle;
  final VoidCallback? onContactSupport;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final body = order.checkoutIncomplete
        ? l.paymentCompactCheckoutIncompleteBody
        : switch (order.failureReason) {
            PaymentFailureReason.declined => l.paymentReasonDeclined,
            PaymentFailureReason.insufficientFunds => l.paymentReasonFunds,
            PaymentFailureReason.storeError => l.paymentReasonStore,
            PaymentFailureReason.timeout => l.paymentReasonTimeout,
            null => l.paymentCompactCheckoutIncompleteBody,
          };
    return CustomPaint(
      painter: const _FailureBackdrop(),
      child: NavigationScrollFrame(
        header: DilkiTopBar(
          leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final scale = (constraints.maxWidth / 390).clamp(0.8, 1.22);
            final contentHeight = math.max(0.0, constraints.maxHeight - NavigationScrollInsets.topOf(context));
            final bottomGap = math.max(
              MediaQuery.paddingOf(context).bottom + 20,
              MediaQuery.sizeOf(context).height * .112,
            );
            return NavigationScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.symmetric(horizontal: 32 * scale),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: contentHeight),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Transform.translate(
                          offset: Offset(-10 * scale, -2 * scale),
                          child: Transform.scale(
                            scale: 1.08,
                            child: Image.asset(
                              PaymentResultArt.failure,
                              key: const ValueKey('payment-failure-art'),
                              height: 182 * scale,
                              width: 210 * scale,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        header: true,
                        liveRegion: true,
                        child: FText(
                          l.paymentNotCompletedTitle,
                          key: const ValueKey('payment-failure-title'),
                          style: FStyle(
                            size: 32 * scale,
                            weight: FontWeight.w700,
                            lineHeight: 34 * scale,
                            letterSpacing: -.8,
                            color: PaymentResultColors.ink,
                          ),
                          align: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: 14 * scale),
                      FText(
                        body,
                        style: FStyle(
                          size: 15.5 * scale,
                          weight: FontWeight.w400,
                          lineHeight: 22 * scale,
                          color: PaymentResultColors.muted,
                        ),
                        align: TextAlign.center,
                      ),
                      SizedBox(height: 39 * scale),
                      _ReassuranceRow(
                        glyph: LucideGlyph.refreshCw,
                        title: l.paymentRecoveryTitle,
                        body: l.paymentRecoveryBody,
                        scale: scale,
                      ),
                      SizedBox(height: 24 * scale),
                      _ReassuranceRow(
                        glyph: LucideGlyph.shieldCheck,
                        title: l.paymentWalletSafeTitle,
                        body: l.paymentWalletSafeBody,
                        scale: scale,
                      ),
                      SizedBox(height: 32 * scale),
                      const Spacer(),
                      _RetryButton(label: l.paymentTryAgain, onTap: onTryAgain, scale: scale),
                      SizedBox(height: 13 * scale),
                      Semantics(
                        link: true,
                        label: l.paymentChooseAnotherBundle,
                        onTap: onChooseAnotherBundle,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onChooseAnotherBundle,
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 12 * scale),
                            child: FText(
                              l.paymentChooseAnotherBundle,
                              style: FStyle(
                                size: 15 * scale,
                                weight: FontWeight.w700,
                                lineHeight: 20 * scale,
                                color: PaymentResultColors.blue,
                              ),
                              align: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                      if (onContactSupport != null)
                        LinkRow(
                          label: l.paymentContactSupport,
                          onTap: onContactSupport,
                          color: PaymentResultColors.blue,
                        ),
                      SizedBox(height: bottomGap),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ReassuranceRow extends StatelessWidget {
  const _ReassuranceRow({required this.glyph, required this.title, required this.body, required this.scale});
  final LucideGlyph glyph;
  final String title, body;
  final double scale;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 48 * scale,
        height: 48 * scale,
        margin: EdgeInsets.only(top: 2 * scale),
        decoration: BoxDecoration(color: PaymentResultColors.lavender, borderRadius: BorderRadius.circular(16 * scale)),
        child: Center(
          child: LucideIcon(glyph, size: 28 * scale, strokeWidth: 1.7, color: PaymentResultColors.blue),
        ),
      ),
      SizedBox(width: 22 * scale),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FText(
              title,
              style: FStyle(
                size: 16 * scale,
                weight: FontWeight.w700,
                lineHeight: 22 * scale,
                color: PaymentResultColors.ink,
              ),
            ),
            SizedBox(height: 2 * scale),
            FText(
              body,
              style: FStyle(
                size: 13.5 * scale,
                weight: FontWeight.w400,
                lineHeight: 18 * scale,
                color: PaymentResultColors.muted,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _RetryButton extends StatefulWidget {
  const _RetryButton({required this.label, required this.onTap, required this.scale});
  final String label;
  final VoidCallback onTap;
  final double scale;
  @override
  State<_RetryButton> createState() => _RetryButtonState();
}

class _RetryButtonState extends State<_RetryButton> {
  bool _pressed = false;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    onTap: widget.onTap,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: DecoratedBox(
        key: const ValueKey('payment-failure-retry'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(40 * widget.scale),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _pressed
                ? const [AppColors.bluePressed, AppColors.bluePressed]
                : const [PaymentResultColors.buttonStart, PaymentResultColors.buttonEnd],
          ),
          boxShadow: [
            BoxShadow(
              color: PaymentResultColors.blue.withValues(alpha: .2),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: 54 * widget.scale),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20 * widget.scale, vertical: 14 * widget.scale),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox.square(
                  dimension: 24 * widget.scale,
                  child: const CustomPaint(painter: _RetryArrow()),
                ),
                SizedBox(width: 14 * widget.scale),
                Flexible(
                  child: FText(
                    widget.label,
                    style: FStyle(
                      size: 17 * widget.scale,
                      weight: FontWeight.w700,
                      lineHeight: 24 * widget.scale,
                      color: AppColors.white,
                    ),
                    align: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RetryArrow extends CustomPainter {
  const _RetryArrow();
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    final stroke = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(21, 12)
        ..arcTo(const Rect.fromLTWH(3, 3, 18, 18), 0, math.pi * 1.5, false)
        ..quadraticBezierTo(17, 3, 21, 8),
      stroke,
    );
    canvas.drawPath(
      Path()
        ..moveTo(21, 3)
        ..lineTo(21, 8)
        ..lineTo(16, 8),
      stroke,
    );
  }

  @override
  bool shouldRepaint(_RetryArrow oldDelegate) => false;
}

class _FailureBackdrop extends CustomPainter {
  const _FailureBackdrop();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = PaymentResultColors.cream);
    void glow(Offset center, double radius, Color color) => canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
    glow(Offset(size.width, size.height * .08), size.width * .78, PaymentResultColors.blueCloud);
    glow(Offset(-size.width * .05, size.height * .94), size.width * .72, PaymentResultColors.coralCloud);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.white.withValues(alpha: .7);
    final topArc = Path()
      ..moveTo(size.width * .715, -10)
      ..cubicTo(
        size.width * .72,
        size.height * .09,
        size.width * .79,
        size.height * .16,
        size.width * 1.02,
        size.height * .215,
      );
    canvas.drawPath(topArc, line);
    final bottomArc = Path()
      ..moveTo(-10, size.height * .855)
      ..cubicTo(
        size.width * .15,
        size.height * .88,
        size.width * .23,
        size.height * .94,
        size.width * .25,
        size.height * 1.02,
      );
    canvas.drawPath(bottomArc, line);
  }

  @override
  bool shouldRepaint(_FailureBackdrop oldDelegate) => false;
}
