import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/offer_popup_colors.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/wallet/offer/data/offer_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Light tint over a soft blur keeps Home visible behind the glass offer.
final _scrim = OfferPopupColors.scrim.withValues(alpha: 0.10);

/// Opens the popup over the current screen. [onBuy] runs the purchase of the offer's bundle
/// while the payment button shows its spinner, and answers false when it failed (the popup says so and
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

  /// Formatted account balance retained for callers; the offer focuses on its package.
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final offer = widget.offer;
    String money(int minor) => NumberFormat.simpleCurrency(
      locale: locale,
      name: offer.price.currency,
      decimalDigits: minor % 100 == 0 ? 0 : 2,
    ).format(minor / 100);
    final price = money(offer.price.amountMinor);
    final original = offer.originalPrice;
    final savings = original != null && original.currency == offer.price.currency
        ? math.max(0, original.amountMinor - offer.price.amountMinor)
        : 0;
    final percent = savings > 0
        ? (NumberFormat.decimalPattern(locale)..maximumFractionDigits = 1).format(savings * 100 / original!.amountMinor)
        : null;

    return PopScope(
      canPop: !_buying,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
                  child: ColoredBox(color: _scrim),
                ),
              ),
            ),
            SafeArea(
              minimum: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 390,
                    maxHeight: math.max(180, mq.size.height - mq.padding.vertical - 36),
                  ),
                  child: RepaintBoundary(
                    key: const ValueKey('home-offer-card'),
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: OfferPopupColors.white.withValues(alpha: .96)),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [OfferPopupColors.cream, OfferPopupColors.treasureLavender, OfferPopupColors.rose],
                          stops: [0, .5, 1],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: OfferPopupColors.shadow.withValues(alpha: .25),
                            blurRadius: 27,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Flexible(
                                fit: FlexFit.loose,
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.fromLTRB(14, 7, 14, 0),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Semantics(
                                        header: true,
                                        label: l.offerClaim,
                                        child: Image.asset(
                                          DiamondArt.offerTreasure,
                                          key: const ValueKey('home-offer-art'),
                                          width: double.infinity,
                                          fit: BoxFit.contain,
                                          excludeFromSemantics: true,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        child: Semantics(
                                          label: savings > 0
                                              ? l.offerDiscountSemantics(price, money(original!.amountMinor))
                                              : price,
                                          excludeSemantics: true,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Row(
                                              key: const ValueKey('home-offer-price'),
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              crossAxisAlignment: CrossAxisAlignment.center,
                                              children: [
                                                if (savings > 0) ...[
                                                  FText.rich(
                                                    TextSpan(
                                                      text: money(original!.amountMinor),
                                                      style: const TextStyle(
                                                        decoration: TextDecoration.lineThrough,
                                                        decorationThickness: 1.5,
                                                      ),
                                                    ),
                                                    key: const ValueKey('home-offer-original-price'),
                                                    style: const FStyle(
                                                      size: 24,
                                                      weight: FontWeight.w700,
                                                      lineHeight: 34,
                                                    ),
                                                    color: OfferPopupColors.oldPrice,
                                                  ),
                                                  const SizedBox(width: 16),
                                                ],
                                                _text(
                                                  price,
                                                  34,
                                                  42,
                                                  color: OfferPopupColors.ink,
                                                  weight: FontWeight.w700,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (savings > 0) ...[
                                        const SizedBox(height: 5),
                                        _text(
                                          l.offerTreasureSavings(money(savings), percent!),
                                          14,
                                          21,
                                          color: OfferPopupColors.blue,
                                          weight: FontWeight.w700,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(14),
                                        gradient: const LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            OfferPopupColors.ctaTop,
                                            OfferPopupColors.blue,
                                            OfferPopupColors.ctaBottom,
                                          ],
                                          stops: [0, .45, 1],
                                        ),
                                      ),
                                      child: Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          key: const ValueKey('home-offer-buy'),
                                          borderRadius: BorderRadius.circular(14),
                                          onTap: _buying ? null : _buy,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(minHeight: 48),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                              child: _buying
                                                  ? const Center(
                                                      child: SizedBox.square(
                                                        dimension: 24,
                                                        child: CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: OfferPopupColors.white,
                                                        ),
                                                      ),
                                                    )
                                                  : Center(
                                                      child: _text(
                                                        l.purchaseContinue(price),
                                                        20,
                                                        28,
                                                        color: OfferPopupColors.white,
                                                        weight: FontWeight.w700,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_failed) ...[
                                      const SizedBox(height: 8),
                                      Semantics(
                                        liveRegion: true,
                                        child: _text(l.storePurchaseFailed, 11, 16, color: OfferPopupColors.error),
                                      ),
                                    ],
                                    const SizedBox(height: 14),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const LucideIcon(
                                          LucideGlyph.shieldCheck,
                                          size: 18,
                                          color: OfferPopupColors.ribbonEnd,
                                          strokeWidth: 2,
                                        ),
                                        const SizedBox(width: 7),
                                        Flexible(
                                          child: _text(
                                            l.offerTreasureSecure,
                                            10,
                                            16,
                                            color: OfferPopupColors.ribbonEnd,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: Semantics(
                              button: true,
                              label: l.offerClose,
                              child: GestureDetector(
                                key: const ValueKey('home-offer-close'),
                                onTap: _buying ? null : _close,
                                behavior: HitTestBehavior.opaque,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: OfferPopupColors.white.withValues(alpha: .65),
                                      border: Border.all(color: OfferPopupColors.white),
                                    ),
                                    child: const Center(
                                      child: LucideIcon(
                                        LucideGlyph.x,
                                        size: 19,
                                        color: OfferPopupColors.ink,
                                        strokeWidth: 2.3,
                                      ),
                                    ),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _text(
  String text,
  double size,
  double height, {
  FontWeight weight = FontWeight.w500,
  Color color = OfferPopupColors.muted,
}) => FText(
  text,
  style: FStyle(size: size, weight: weight, lineHeight: height),
  color: color,
  align: TextAlign.center,
);
