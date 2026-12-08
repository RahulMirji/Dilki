import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/purchase_sheet_colors.dart';
import 'package:dilki_mobile/core/theme/wallet_colors.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_quotes.dart';
import 'package:dilki_mobile/features/wallet/store/data/recharge_usage.dart';
import 'package:dilki_mobile/features/wallet/store/data/store_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/diamond_art.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_drawing/path_drawing.dart';

Future<bool?> showRechargeQuote(
  BuildContext context,
  RechargeQuote quote, {
  int? bundleIndex,
  bool popular = false,
  String? iconAsset,
}) => showPackagePurchase(
  context,
  StoreBundle(
    id: quote.id,
    name: quote.bundleName,
    diamonds: quote.diamonds,
    subunitsPerDiamond: quote.denomination,
    price: quote.price,
    bonusPercent: 0,
    vip: false,
    popular: popular,
  ),
  quote: quote,
  bundleIndex: bundleIndex,
  popular: popular,
  iconAsset: iconAsset,
);

Future<bool?> showPackagePurchase(
  BuildContext context,
  StoreBundle bundle, {
  RechargeQuote? quote,
  RechargeUsageRates? usageRates,
  int? bundleIndex,
  bool popular = false,
  String? iconAsset,
}) {
  var completed = false;
  return showDilkiSheet<bool>(
    context,
    builder: (context) => PackagePurchaseSheet(
      bundle: bundle,
      quote: quote,
      usageRates: quote?.usageRates ?? usageRates,
      bundleIndex: bundleIndex,
      popular: popular,
      iconAsset: iconAsset,
      onContinue: () {
        if (completed) return;
        completed = true;
        Navigator.of(context).pop(true);
      },
      onClose: () {
        if (completed) return;
        completed = true;
        Navigator.of(context).pop(false);
      },
    ),
  );
}

/// Confirmation sheet matching the reference Diamond Package modal while staying isolated from checkout execution.
class PackagePurchaseSheet extends StatelessWidget {
  const PackagePurchaseSheet({
    super.key,
    required this.bundle,
    required this.onContinue,
    required this.onClose,
    this.quote,
    this.usageRates,
    this.bundleIndex,
    this.popular = false,
    this.iconAsset,
  });

  final StoreBundle bundle;
  final RechargeQuote? quote;
  final RechargeUsageRates? usageRates;
  final int? bundleIndex;
  final bool popular;
  final String? iconAsset;
  final VoidCallback onContinue;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final denomination = quote?.denomination ?? bundle.subunitsPerDiamond;
    final quantity = quote?.diamonds ?? bundle.diamonds;
    final price = rupeeAmount((quote?.price ?? bundle.price).amountMinor, locale: locale);
    final name = quote?.bundleName ?? bundle.name;
    final rates = quote?.usageRates ?? usageRates;
    final isPopular = popular || bundle.popular;
    final isVip = !isPopular && bundle.vip;
    final asset =
        iconAsset ??
        DiamondArt.bundleAsset(
          index: bundleIndex,
          bundleId: bundle.id,
          bundleName: name,
          diamonds: quantity,
          denomination: denomination,
        );

    final bottom = MediaQuery.paddingOf(context).bottom;
    final maxHeight = MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).top - 16;
    final width = MediaQuery.sizeOf(context).width;
    // Reference coordinates use the sheet's inner phone width, excluding the handset frame.
    final scale = width / 390;
    double px(double value) => value * scale;
    final stackedRow = width < 340 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final number = NumberFormat.decimalPattern(locale)..maximumFractionDigits = 2;
    final formattedQuantity = number.format(quantity / denomination);

    String duration(int seconds) => seconds >= 60
        ? seconds % 60 == 0
              ? l.purchaseMinutes(seconds ~/ 60)
              : l.purchaseMinutesSeconds(seconds ~/ 60, seconds % 60)
        : l.purchaseSeconds(seconds);

    Widget copy(
      String text,
      double size,
      double height, {
      Color color = PurchaseSheetColors.ink,
      FontWeight weight = FontWeight.w500,
      TextAlign align = TextAlign.start,
    }) => _copy(text, px(size), px(height), color: color, weight: weight, align: align);

    final quantityStyle = FStyle(
      size: px(28),
      weight: FontWeight.w700,
      lineHeight: px(34),
      letterSpacing: px(-0.4),
      color: PurchaseSheetColors.ink,
    );
    final unitStyle = quantityStyle
        .copyWith(size: px(27))
        .textStyle(text: l.storeDiamonds)
        .copyWith(wordSpacing: px(5));
    const dividerColor = PurchaseSheetColors.divider;

    Widget benefit(LucideGlyph glyph, String value, String label, String rate, String key) => _BenefitRow(
      key: ValueKey(key),
      icon: glyph == LucideGlyph.messageSquare
          ? _ChatDotsIcon(size: px(15.5), color: PurchaseSheetColors.ink)
          : LucideIcon(glyph, size: px(15.5), color: PurchaseSheetColors.ink, strokeWidth: 1.8),
      value: value,
      label: label,
      rate: rate,
      stacked: stackedRow,
      scale: scale,
    );

    return SizedBox(
      width: double.infinity,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: math.max(180, maxHeight)),
        child: RepaintBoundary(
          key: const ValueKey('package-purchase-sheet'),
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(px(24))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: px(37.5),
                  child: Stack(
                    children: [
                      Positioned(
                        top: px(12),
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            key: const ValueKey('package-drag-handle'),
                            width: px(40),
                            height: px(4.5),
                            decoration: BoxDecoration(
                              color: PurchaseSheetColors.handle,
                              borderRadius: BorderRadius.circular(px(3)),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: px(6),
                        right: px(10),
                        child: Semantics(
                          button: true,
                          label: l.hostsClose,
                          child: GestureDetector(
                            key: const ValueKey('package-close'),
                            behavior: HitTestBehavior.opaque,
                            onTap: onClose,
                            child: Padding(
                              padding: EdgeInsets.all(px(8)),
                              child: LucideIcon(
                                LucideGlyph.x,
                                size: px(16),
                                color: PurchaseSheetColors.muted,
                                strokeWidth: 2.1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  fit: FlexFit.loose,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(px(9.5), 0, px(9.5), px(8.5) + bottom),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(px(22)),
                      child: Container(
                        key: const ValueKey('package-purchase-card'),
                        decoration: const BoxDecoration(color: PurchaseSheetColors.headerBlue),
                        foregroundDecoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(px(22)),
                          border: Border.all(color: PurchaseSheetColors.outline, width: px(1.25)),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ConstrainedBox(
                              constraints: BoxConstraints(minHeight: px(43.5)),
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(px(24), px(10), px(20.5), px(10)),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: FText(
                                        name == null ? l.purchaseDefaultTitle : l.purchaseTitle(name),
                                        style: FStyle(size: px(15.75), weight: FontWeight.w700, lineHeight: px(22)),
                                        color: AppColors.white,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (isPopular || isVip) ...[
                                      SizedBox(width: px(8)),
                                      _HeaderBadge(
                                        key: const ValueKey('package-popular-badge'),
                                        label: (isPopular ? l.storePopular : l.storeVip).toUpperCase(),
                                        popular: isPopular,
                                        scale: scale,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            Flexible(
                              fit: FlexFit.loose,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(px(18)),
                                    bottom: Radius.circular(px(20)),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Flexible(
                                      fit: FlexFit.loose,
                                      child: SingleChildScrollView(
                                        padding: EdgeInsets.fromLTRB(px(20.25), px(17), px(20.25), 0),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            ConstrainedBox(
                                              key: const ValueKey('package-summary'),
                                              constraints: BoxConstraints(minHeight: px(55)),
                                              child: Row(
                                                children: [
                                                  SizedBox(
                                                    width: px(56),
                                                    height: px(55),
                                                    child: OverflowBox(
                                                      maxWidth: px(74),
                                                      maxHeight: px(73),
                                                      child: Image.asset(
                                                        asset,
                                                        key: const ValueKey('package-icon'),
                                                        width: px(74),
                                                        height: px(73),
                                                        fit: BoxFit.contain,
                                                        filterQuality: FilterQuality.medium,
                                                        excludeFromSemantics: true,
                                                      ),
                                                    ),
                                                  ),
                                                  SizedBox(width: px(15)),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        FittedBox(
                                                          fit: BoxFit.scaleDown,
                                                          alignment: Alignment.centerLeft,
                                                          child: FText.rich(
                                                            TextSpan(
                                                              children: [
                                                                TextSpan(text: formattedQuantity),
                                                                TextSpan(text: ' ${l.storeDiamonds}', style: unitStyle),
                                                              ],
                                                            ),
                                                            style: quantityStyle,
                                                          ),
                                                        ),
                                                        SizedBox(height: px(1)),
                                                        copy(
                                                          l.purchaseOneTime,
                                                          13.5,
                                                          18,
                                                          color: PurchaseSheetColors.muted,
                                                        ),
                                                        if ((quote?.discountPaise ?? 0) > 0) ...[
                                                          SizedBox(height: px(2)),
                                                          copy(
                                                            l.promoQuoteSavings(
                                                              rupeeAmount(quote!.discountPaise, locale: locale),
                                                            ),
                                                            11.5,
                                                            15,
                                                            color: WalletColors.link,
                                                            weight: FontWeight.w600,
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            SizedBox(height: px(23)),
                                            Wrap(
                                              key: const ValueKey('package-benefits-heading'),
                                              crossAxisAlignment: WrapCrossAlignment.center,
                                              spacing: px(11),
                                              runSpacing: px(6),
                                              children: [
                                                copy(l.purchaseBenefitsTitle, 16, 22, weight: FontWeight.w700),
                                                Container(
                                                  padding: EdgeInsets.symmetric(horizontal: px(7.5), vertical: px(3)),
                                                  decoration: BoxDecoration(
                                                    color: PurchaseSheetColors.iconFill,
                                                    borderRadius: BorderRadius.circular(px(7)),
                                                  ),
                                                  child: copy(
                                                    l.purchaseBenefitsEquivalentUsage,
                                                    12,
                                                    16,
                                                    color: PurchaseSheetColors.link,
                                                    weight: FontWeight.w400,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            SizedBox(height: px(7)),
                                            if (rates != null) ...[
                                              benefit(
                                                LucideGlyph.phone,
                                                duration(rates.voiceSeconds(quantity)),
                                                l.purchaseVoice,
                                                l.purchaseMinuteRate(
                                                  number.format(rates.voiceSubunitsPerMinute / denomination),
                                                ),
                                                'package-benefit-voice',
                                              ),
                                              Divider(height: px(.5), thickness: px(.5), color: dividerColor),
                                              benefit(
                                                LucideGlyph.video,
                                                duration(rates.videoSeconds(quantity)),
                                                l.purchaseVideo,
                                                l.purchaseMinuteRate(
                                                  number.format(rates.videoSubunitsPerMinute / denomination),
                                                ),
                                                'package-benefit-video',
                                              ),
                                              Divider(height: px(.5), thickness: px(.5), color: dividerColor),
                                              benefit(
                                                LucideGlyph.messageSquare,
                                                number.format(rates.chatMessages(quantity)),
                                                l.purchaseChat,
                                                l.purchaseChatRate(
                                                  number.format(rates.chatSubunitsPerBlock / denomination),
                                                  rates.chatMessagesPerBlock,
                                                ),
                                                'package-benefit-chat',
                                              ),
                                              Divider(height: px(.5), thickness: px(.5), color: dividerColor),
                                            ] else ...[
                                              Padding(
                                                padding: EdgeInsets.symmetric(vertical: px(12)),
                                                child: copy(
                                                  l.purchaseUnavailable,
                                                  13,
                                                  19,
                                                  color: PurchaseSheetColors.muted,
                                                ),
                                              ),
                                              Divider(height: px(.5), thickness: px(.5), color: dividerColor),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(px(12.5), px(28.5), px(12.5), px(14)),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Semantics(
                                            button: true,
                                            label: l.purchaseContinue(price),
                                            child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                borderRadius: BorderRadius.circular(px(12.5)),
                                                gradient: const LinearGradient(
                                                  begin: Alignment.topCenter,
                                                  end: Alignment.bottomCenter,
                                                  colors: [PurchaseSheetColors.blue, PurchaseSheetColors.blueEnd],
                                                ),
                                              ),
                                              child: Material(
                                                color: Colors.transparent,
                                                child: InkWell(
                                                  key: const ValueKey('package-pay'),
                                                  borderRadius: BorderRadius.circular(px(12.5)),
                                                  onTap: onContinue,
                                                  child: ConstrainedBox(
                                                    constraints: BoxConstraints(minHeight: px(45)),
                                                    child: Padding(
                                                      padding: EdgeInsets.symmetric(
                                                        horizontal: px(16),
                                                        vertical: px(10),
                                                      ),
                                                      child: Center(
                                                        child: copy(
                                                          l.purchaseContinue(price),
                                                          20,
                                                          25,
                                                          color: AppColors.white,
                                                          weight: FontWeight.w700,
                                                          align: TextAlign.center,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          SizedBox(height: px(10)),
                                          Row(
                                            key: const ValueKey('package-secure-footer'),
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              LucideIcon(
                                                LucideGlyph.shieldCheck,
                                                size: px(17),
                                                color: PurchaseSheetColors.muted,
                                                strokeWidth: 1.6,
                                              ),
                                              SizedBox(width: px(7)),
                                              Flexible(
                                                child: FText.rich(
                                                  TextSpan(
                                                    children: [
                                                      TextSpan(text: '${l.purchaseSecurePrefix} '),
                                                      TextSpan(
                                                        text: l.purchasePaymentBrand,
                                                        style: const TextStyle(
                                                          fontWeight: FontWeight.w700,
                                                          fontStyle: FontStyle.italic,
                                                          color: PurchaseSheetColors.ink,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  style: FStyle(
                                                    size: px(10),
                                                    weight: FontWeight.w500,
                                                    lineHeight: px(17),
                                                  ),
                                                  color: PurchaseSheetColors.muted,
                                                  align: TextAlign.center,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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
    );
  }
}

Widget _copy(
  String text,
  double size,
  double height, {
  Color color = WalletColors.ink,
  FontWeight weight = FontWeight.w500,
  TextAlign align = TextAlign.start,
}) => FText(
  text,
  style: FStyle(size: size, weight: weight, lineHeight: height),
  color: color,
  align: align,
);

class _HeaderBadge extends StatelessWidget {
  const _HeaderBadge({super.key, required this.label, required this.popular, required this.scale});

  final String label;
  final bool popular;
  final double scale;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.symmetric(horizontal: 9 * scale, vertical: 3.5 * scale),
    decoration: BoxDecoration(color: PurchaseSheetColors.popularFill, borderRadius: BorderRadius.circular(999)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (popular)
          CustomPaint(size: Size(12 * scale, 12 * scale), painter: const _FlamePainter(PurchaseSheetColors.popularInk))
        else
          LucideIcon(LucideGlyph.crown, size: 12 * scale, color: PurchaseSheetColors.popularInk, strokeWidth: 2.1),
        SizedBox(width: 4 * scale),
        FText(
          label,
          style: FStyle(size: 8.7 * scale, weight: FontWeight.w700, lineHeight: 14 * scale, letterSpacing: .1 * scale),
          color: PurchaseSheetColors.popularInk,
          maxLines: 1,
        ),
      ],
    ),
  );
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
    required this.rate,
    required this.stacked,
    required this.scale,
  });

  final Widget icon;
  final String value;
  final String label;
  final String rate;
  final bool stacked;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final description = FText.rich(
      TextSpan(
        children: [
          TextSpan(
            text: value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: ' $label'),
        ],
      ),
      style: FStyle(size: 12 * scale, weight: FontWeight.w400, lineHeight: 18 * scale),
      color: PurchaseSheetColors.ink,
    );
    final rateCopy = _copy(
      rate,
      10 * scale,
      16 * scale,
      color: PurchaseSheetColors.muted,
      weight: FontWeight.w400,
      align: stacked ? TextAlign.start : TextAlign.end,
    );

    return Padding(
      padding: EdgeInsets.only(left: 1.5 * scale, top: 5.25 * scale, bottom: 5.25 * scale),
      child: Row(
        crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.center,
        children: [
          Container(
            width: 24.5 * scale,
            height: 24.5 * scale,
            decoration: BoxDecoration(
              color: PurchaseSheetColors.iconFill,
              borderRadius: BorderRadius.circular(8 * scale),
            ),
            alignment: Alignment.center,
            child: icon,
          ),
          SizedBox(width: 14.5 * scale),
          if (stacked)
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [description, const SizedBox(height: 2), rateCopy],
              ),
            )
          else ...[
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: description),
              ),
            ),
            const SizedBox(width: 8),
            rateCopy,
          ],
        ],
      ),
    );
  }
}

class _FlamePainter extends CustomPainter {
  const _FlamePainter(this.color);

  final Color color;

  static final Path _flamePath = parseSvgPathData(
    'M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 '
    '.5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(
      _flamePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.color != color;
}

class _ChatDotsIcon extends StatelessWidget {
  const _ChatDotsIcon({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _ChatDotsPainter(color)),
  );
}

class _ChatDotsPainter extends CustomPainter {
  const _ChatDotsPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24;
    canvas.save();
    canvas.scale(scale);
    canvas.drawPath(
      LucideIcon.pathOf(LucideGlyph.messageSquare),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 / scale
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
    final dot = Paint()..color = color;
    for (final point in const [Offset(8, 8), Offset(12, 8), Offset(16, 8), Offset(8, 12), Offset(12, 12)]) {
      canvas.drawCircle(point, 1.05, dot);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChatDotsPainter old) => old.color != color;
}
