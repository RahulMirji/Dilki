import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/gem.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/hosts/diamond_pill.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

// The Explore offer popup (no design frame yet). Laid out after the reference the client sent:
// the balance pill and a close button at the top, a two-line headline, the offer card with the
// diamonds, the countdown and the price, a pile of gems along its bottom, and Buy Now under it.
// Colors are the app's own: a Navy scrim, the Blue gradient card with a Cream rim, Coral for
// the call to action and the discount.

/// Navy at 64% over a 6 px blur: the app stays visible behind the popup, dimmed and soft.
final _scrim = AppColors.navy.withValues(alpha: 0.64);

/// Opens the popup over the current screen. [onBuy] runs the purchase of the offer's bundle
/// while Buy Now shows its spinner, and answers false when it failed (the popup says so and
/// stays open; a toast would sit under the scrim).
Future<void> showOfferPopup(
  BuildContext context, {
  required WalletOffer offer,
  required String? balance,
  required Future<bool> Function() onBuy,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    // The page paints its own blurred scrim; the barrier only catches the taps.
    barrierColor: AppColors.navy.withValues(alpha: 0),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, _, _) =>
        OfferPopup(offer: offer, balance: balance, onBuy: onBuy, onClose: () => Navigator.of(context).pop()),
    transitionBuilder: (context, animation, _, child) {
      final curve = CurvedAnimation(parent: animation, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
      return FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(scale: Tween(begin: 0.9, end: 1.0).animate(curve), child: child),
      );
    },
  );
}

/// The popup's content over the scrim. Closes itself when the countdown reaches zero.
class OfferPopup extends ConsumerStatefulWidget {
  const OfferPopup({super.key, required this.offer, required this.balance, required this.onBuy, required this.onClose});

  final WalletOffer offer;

  /// The formatted diamond balance for the pill; null hides it.
  final String? balance;
  final Future<bool> Function() onBuy;
  final VoidCallback onClose;

  @override
  ConsumerState<OfferPopup> createState() => _OfferPopupState();
}

class _OfferPopupState extends ConsumerState<OfferPopup> {
  Timer? _tick;
  bool _buying = false;
  bool _failed = false;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    if (widget.offer.expiresAt != null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        if (widget.offer.expired(ref.read(clockProvider)()) && !_buying) {
          _close();
        } else {
          setState(() {});
        }
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _close() {
    if (_closed || _buying) return;
    _closed = true;
    _tick?.cancel();
    widget.onClose();
  }

  Future<void> _buy() async {
    if (_buying) return;
    setState(() {
      _buying = true;
      _failed = false;
    });
    final ok = await widget.onBuy();
    if (mounted) {
      setState(() {
        _buying = false;
        _failed = !ok;
      });
      if (ok) _close();
    }
  }

  static const _headlineTop = FStyle(size: 26, weight: FontWeight.w700, lineHeight: 32, letterSpacing: -0.4);
  static const _headline = FStyle(size: 30, weight: FontWeight.w700, lineHeight: 36, letterSpacing: -0.6);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final mq = MediaQuery.of(context);
    final offer = widget.offer;
    final expires = offer.expiresAt;
    final left = expires?.difference(ref.watch(clockProvider)().add(offer.serverOffset));
    final balance = widget.balance;
    final reminder = offer.kind == OfferKind.reminder;
    final promo = offer.kind == OfferKind.promo;

    return PopScope(
      canPop: !_buying,
      child: Material(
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
            Positioned(
              left: 16,
              right: 16,
              top: mq.padding.top + 8,
              child: Row(
                children: [
                  if (balance != null)
                    DiamondPill(
                      value: balance,
                      semanticLabel: l.offerBalanceSemantics(balance),
                      onTap: null,
                      plus: false,
                    ),
                  const Spacer(),
                  TopBarButton(glyph: LucideGlyph.x, semanticLabel: l.offerClose, onDark: true, onTap: _close),
                ],
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 340, maxHeight: mq.size.height - mq.padding.vertical - 100),
                  child: SingleChildScrollView(
                    child: Semantics(
                      scopesRoute: true,
                      namesRoute: true,
                      explicitChildNodes: true,
                      label: reminder
                          ? l.promoReminderTitle
                          : promo
                          ? l.offerTitlePromo
                          : l.offerTitleFirst,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          FText(
                            reminder
                                ? l.promoReminderEyebrow
                                : promo
                                ? l.offerEyebrowPromo
                                : l.offerEyebrowFirst,
                            style: _headlineTop,
                            color: AppColors.cream,
                            align: TextAlign.center,
                            maxLines: 1,
                          ),
                          Semantics(
                            header: true,
                            child: FText(
                              reminder
                                  ? l.promoReminderHeadline
                                  : promo
                                  ? l.offerHeadlinePromo
                                  : l.offerHeadlineFirst,
                              style: _headline,
                              color: AppColors.white,
                              align: TextAlign.center,
                              maxLines: 2,
                            ),
                          ),
                          const SizedBox(height: 20),
                          _OfferCard(offer: offer, left: left),
                          if (offer.maxDiscountPaise > 0) ...[
                            const SizedBox(height: 12),
                            FText(
                              l.promoTerms(
                                rupeeAmount(offer.maxDiscountPaise, locale: locale),
                                rupeeAmount(offer.minRechargePaise, locale: locale),
                              ),
                              style: AppText.caption,
                              color: AppColors.white,
                              align: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 24),
                          Center(
                            child: SizedBox(
                              width: 220,
                              child: DilkiButton(
                                label: offer.resumeQuoteId != null ? l.promoResume : l.offerBuyNow,
                                kind: DilkiButtonKind.coral,
                                loading: _buying,
                                onPressed: _buy,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (_failed)
                            Semantics(
                              liveRegion: true,
                              child: FText(
                                l.storePurchaseFailed,
                                style: AppText.label,
                                color: AppColors.cream,
                                align: TextAlign.center,
                                maxLines: 2,
                              ),
                            )
                          else
                            FText(
                              l.storeSecurityNotice,
                              style: AppText.caption,
                              color: AppColors.white.withValues(alpha: 0.72),
                              align: TextAlign.center,
                              maxLines: 2,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Blue card: the diamonds, the countdown pill, the price (the old one struck through) and
/// a pile of gems along the bottom edge. A Coral "-40%" tag sits on the top-right corner.
class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer, required this.left});

  final WalletOffer offer;

  /// Time until the offer ends; null hides the countdown.
  final Duration? left;

  static const _amount = FStyle(size: 40, weight: FontWeight.w700, lineHeight: 48, letterSpacing: -0.8);
  static const _price = FStyle(size: 28, weight: FontWeight.w700, lineHeight: 34);
  static const _was = FStyle(size: 20, weight: FontWeight.w600, lineHeight: 34);
  static const _clock = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 28, letterSpacing: 0.5);
  static const _tag = FStyle(size: 14, weight: FontWeight.w700, lineHeight: 20);

  /// "23:59:46": hours, minutes and seconds left, rounded up.
  static String _hms(Duration d) {
    final secs = d.isNegative ? 0 : (d.inMilliseconds / 1000).ceil();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(secs ~/ 3600)}:${two(secs ~/ 60 % 60)}:${two(secs % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final diamonds = diamondAmount(offer.diamonds, denomination: offer.subunitsPerDiamond, locale: locale);
    String money(Money m) => NumberFormat.simpleCurrency(
      locale: locale,
      name: m.currency,
      decimalDigits: m.amountMinor % 100 == 0 ? 0 : 2,
    ).format(m.amountMinor / 100);
    final price = money(offer.price);
    final was = offer.originalPrice == null ? null : money(offer.originalPrice!);
    final discount = offer.discountPercent;
    final left = this.left;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CustomPaint(
          painter: const _CardPainter(),
          size: const Size(double.infinity, 0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Stack(
              children: [
                const Positioned(left: 0, right: 0, bottom: 0, height: 96, child: _GemPile()),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 88),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        label: l.offerDiamondsSemantics(diamonds),
                        excludeSemantics: true,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const LucideIcon(LucideGlyph.gem, size: 34, color: AppColors.cream, strokeWidth: 2.2),
                            const SizedBox(width: 10),
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: FText(diamonds, style: _amount, color: AppColors.white, maxLines: 1),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (offer.bonusDiamonds > 0) ...[
                        const SizedBox(height: 2),
                        FText(
                          l.offerBonus(
                            diamondAmount(offer.bonusDiamonds, denomination: offer.subunitsPerDiamond, locale: locale),
                          ),
                          style: AppText.label,
                          color: AppColors.cream,
                          align: TextAlign.center,
                          maxLines: 1,
                        ),
                      ],
                      if (left != null) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          label: l.offerExpiresSemantics(_hms(left)),
                          excludeSemantics: true,
                          child: Center(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: AppColors.navy.withValues(alpha: 0.28),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: AppColors.white.withValues(alpha: 0.24)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(28, 8, 28, 10),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    FText(
                                      l.offerExpiresIn,
                                      style: AppText.caption,
                                      color: AppColors.white,
                                      maxLines: 1,
                                    ),
                                    FText(_hms(left), style: _clock, color: AppColors.cream, maxLines: 1),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Semantics(
                        label: was == null ? l.offerPriceSemantics(price) : l.offerDiscountSemantics(price, was),
                        excludeSemantics: true,
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 4,

                          children: [
                            if (was != null) ...[
                              FText.rich(
                                TextSpan(
                                  text: was,
                                  style: _was.textStyle(
                                    color: AppColors.white.withValues(alpha: 0.64),
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                                style: _was,
                                maxLines: 1,
                              ),
                              const SizedBox(width: 10),
                            ],
                            FText(price, style: _price, color: AppColors.white, maxLines: 1),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (discount != null && discount > 0)
          Positioned(
            top: -12,
            right: 16,
            child: ExcludeSemantics(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.coral,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.cream, width: 2),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 3, 12, 5),
                  child: FText(l.offerDiscountTag(discount), style: _tag, color: AppColors.white, maxLines: 1),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The card's surface: the `g-blue` gradient under the Blue glow, a 2.5 px Cream rim (the
/// reference's gold frame in the app's palette) and a soft White sheen on the top half.
class _CardPainter extends CustomPainter {
  const _CardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = svgRRect(rect, 28);
    paintSvgShadow(canvas, rrect, AppShadows.glowBlue);
    canvas.drawRRect(rrect, Paint()..shader = AppGradients.blue.shader(rect));
    final sheen = SvgGradient(0, 0, 0, 1, [
      (0, AppColors.white.withValues(alpha: 0.22)),
      (0.5, AppColors.white.withValues(alpha: 0)),
    ]);
    canvas.drawRRect(rrect, Paint()..shader = sheen.shader(rect));
    canvas.drawRRect(
      rrect.deflate(1.25),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.cream,
    );
  }

  @override
  bool shouldRepaint(_CardPainter old) => false;
}

/// Gems heaped along the card's bottom, taller at the sides (the reference's coin pile).
class _GemPile extends StatelessWidget {
  const _GemPile();

  // (x share of the width, bottom, size, turn in radians, alpha).
  static const _gems = [
    (0.02, 36.0, 34.0, -0.35, 0.9),
    (0.10, 6.0, 40.0, 0.2, 1.0),
    (0.22, -6.0, 30.0, -0.15, 0.85),
    (0.33, -10.0, 26.0, 0.3, 0.7),
    (0.45, -12.0, 24.0, -0.2, 0.6),
    (0.56, -10.0, 26.0, 0.15, 0.7),
    (0.66, -6.0, 30.0, -0.3, 0.85),
    (0.76, 4.0, 38.0, 0.25, 1.0),
    (0.86, 30.0, 32.0, -0.2, 0.9),
    (0.80, 54.0, 22.0, 0.4, 0.75),
    (0.08, 58.0, 20.0, 0.35, 0.7),
  ];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            for (final (x, bottom, size, turn, alpha) in _gems)
              Positioned(
                left: x * c.maxWidth,
                bottom: bottom,
                child: Transform.rotate(
                  angle: turn,
                  child: GemArt(size: size, alpha: alpha),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
