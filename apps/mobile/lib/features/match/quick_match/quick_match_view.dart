import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/button_ui.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 13.1 Quick Match Picker (`qm_sheet()`): title, the Voice and Video cards, the balance line,
/// "Match my languages first" and Start Matching (or Recharge when the balance is too low).
class QuickMatchSheetView extends StatelessWidget {
  const QuickMatchSheetView({
    super.key,
    required this.selected,
    required this.quote,
    required this.offline,
    required this.matchLanguages,
    required this.onSelect,
    required this.onMatchLanguages,
    required this.onStart,
    required this.onRecharge,
  });

  final MatchMode? selected;

  /// Null while the prices load.
  final MatchQuote? quote;
  final bool offline;
  final bool? matchLanguages;
  final ValueChanged<MatchMode> onSelect;
  final ValueChanged<bool> onMatchLanguages;
  final VoidCallback onStart;
  final VoidCallback onRecharge;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final q = quote;
    final sel = selected;
    final mq = q != null && sel != null ? q.of(sel) : null;
    final low = mq != null && mq.coversMinutes < 1;
    final start = !offline && mq != null ? onStart : null;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 34 + MediaQuery.paddingOf(context).bottom - 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FText(l.qmTitle, style: AppText.h3, color: AppColors.navy),
            const SizedBox(height: 16),
            if (offline)
              // The frame gives the banner a 60 px band above the mode cards (`qm_sheet`).
              SizedBox(
                height: 60,
                child: OverflowBox(
                  maxHeight: double.infinity,
                  alignment: Alignment.topCenter,
                  child: PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
                ),
              ),
            Row(
              children: [
                for (final m in MatchMode.values) ...[
                  if (m == MatchMode.video) const SizedBox(width: 12),
                  // The two cards share the row (165 each at 390, as in the frame).
                  Expanded(
                    child: _ModeCard(
                      mode: m,
                      label: m == MatchMode.voice ? l.qmVoice : l.qmVideo,
                      selected: sel == m,
                      price: q?.of(m).fromPrice,
                      few: q?.of(m).fewOnline ?? false,
                      onTap: () => onSelect(m),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 38,
              child: Align(
                alignment: Alignment.topLeft,
                child: low
                    ? InlineMessage(message: l.qmBalanceLow, color: AppColors.warning, glyph: LucideGlyph.alertTriangle)
                    : mq == null
                    ? null
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LucideIcon(LucideGlyph.gem, size: 20, color: AppColors.blue),
                          const SizedBox(width: 8),
                          Expanded(child: FText(l.qmBalanceCovers(mq.coversMinutes), style: AppText.notice)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 64,
                    top: 0,
                    child: BaselineBox(
                      baseline: 27,
                      style: AppText.bodyMedium,
                      child: FText(l.qmMatchLanguages, style: AppText.bodyMedium, color: AppColors.navy, maxLines: 1),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 6,
                    child: DilkiSwitch(
                      on: matchLanguages ?? false,
                      label: l.qmMatchLanguages,
                      onChanged: matchLanguages == null ? null : onMatchLanguages,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (low)
              DilkiButton(label: l.qmRecharge, onPressed: onRecharge)
            else if (offline && mq != null)
              OfflineAction(
                label: l.qmStart,
                onPressed: onStart,
                child: DilkiButton(label: l.qmStart, onPressed: null),
              )
            else
              DilkiButton(label: l.qmStart, onPressed: start),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.label,
    required this.selected,
    required this.price,
    required this.few,
    required this.onTap,
  });

  final MatchMode mode;
  final String label;
  final bool selected;
  final int? price;
  final bool few;
  final VoidCallback onTap;

  static const _caption = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 18, color: AppColors.slate);
  static const _warn = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16, color: AppColors.warning);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final price = this.price;
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 16,
          top: 16,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: selected ? AppColors.white : AppColors.blueTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: LucideIcon(mode == MatchMode.voice ? LucideGlyph.phone : LucideGlyph.video, color: AppColors.blue),
            ),
          ),
        ),
        if (selected)
          const Positioned(
            right: 16,
            top: 16,
            child: SizedBox.square(
              dimension: 24,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.blue, shape: BoxShape.circle),
                child: Center(child: LucideIcon(LucideGlyph.check, size: 14, color: AppColors.white)),
              ),
            ),
          ),
        Positioned(
          left: 16,
          top: 0,
          child: BaselineBox(
            baseline: 95,
            style: AppText.h4,
            child: FText(label, style: AppText.h4, color: AppColors.navy, maxLines: 1),
          ),
        ),
        if (price == null)
          const Positioned(left: 16, top: 102, child: Skeleton(width: 90, height: 12))
        else
          Positioned(
            left: 16,
            top: 0,
            child: BaselineBox(
              baseline: 112,
              style: _caption,
              child: FText.rich(
                TextSpan(
                  children: [
                    TextSpan(text: '${l.qmFrom(price)} '),
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: Padding(padding: EdgeInsets.only(right: 2), child: _Gem()),
                    ),
                    TextSpan(text: l.qmPerMinute),
                  ],
                ),
                style: _caption,
                maxLines: 1,
              ),
            ),
          ),
        if (few) Positioned(left: 76, top: 24, child: FText(l.qmFewHosts, style: _warn, maxLines: 2)),
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      label: price == null ? label : '$label, ${l.qmFrom(price)}${l.qmPerMinute}',
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 128,
          child: CustomPaint(
            painter: selected ? const _SelectedPainter() : const GlassPainter(radius: 20),
            child: content,
          ),
        ),
      ),
    );
  }
}

/// The 14 px gem of the price, on the text baseline the way the frame places it (top 11 px
/// above the baseline).
class _Gem extends StatelessWidget {
  const _Gem();

  @override
  Widget build(BuildContext context) => const SizedBox(
    width: 14,
    height: 11,
    child: OverflowBox(
      alignment: Alignment.topLeft,
      maxHeight: 14,
      child: LucideIcon(LucideGlyph.gem, size: 14, color: AppColors.blue),
    ),
  );
}

class _SelectedPainter extends CustomPainter {
  const _SelectedPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2), 16);
    canvas.drawRRect(rr, Paint()..color = AppColors.blueTint);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.blue,
    );
  }

  @override
  bool shouldRepaint(_SelectedPainter old) => false;
}

/// Switch (`switch()` of the generator): 52 x 32 track (Blue on, Disabled Button off), 26 px
/// White knob with `sh-sm`, in a 48 px tall touch area.
class DilkiSwitch extends StatelessWidget {
  const DilkiSwitch({super.key, required this.on, required this.label, required this.onChanged});

  final bool on;
  final String label;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cb = onChanged;
    return Semantics(
      toggled: on,
      label: label,
      enabled: cb != null,
      onTap: cb == null ? null : () => cb(!on),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: cb == null ? null : () => cb(!on),
        child: SizedBox(width: 52, height: 32, child: CustomPaint(painter: _SwitchPainter(on))),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  const _SwitchPainter(this.on);
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(svgRRect(Offset.zero & size, 16), Paint()..color = on ? AppColors.blue : AppColors.disabledButton);
    final kx = on ? size.width - 3 - 13 : 3 + 13.0;
    final knob = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset(kx, 16), radius: 13),
      const Radius.circular(13),
    );
    paintSvgShadow(canvas, knob, AppShadows.small);
    canvas.drawRRect(knob, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_SwitchPainter old) => old.on != on;
}
