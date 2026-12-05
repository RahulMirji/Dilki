import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// The TopBar (T1 Standard) of the frames: 56 high under the status bar, a 48 x 48 back or
/// close target at x 12 with a 44 px frosted circle and a 24 px Navy icon at x 24, an optional
/// step progress centered at y 26, and an optional right action mirrored at x 330.
///
/// [trailing2] is the second right action, its 48 px target ending at x 330 (`topbar1(right2=)`).
/// [largeTitle] is the T2 tab-root title: H2 (26/700) at x 24 on the frame baseline 86 (39 in the
/// bar). T3 Media uses [TopBarButtonLook.media] buttons; T4 (sheet header) is [SheetTopBar].
class DilkiTopBar extends StatelessWidget {
  const DilkiTopBar({
    super.key,
    this.leading,
    this.center,
    this.trailing,
    this.title,
    this.titleColor = AppColors.navy,
    this.trailing2,
    this.largeTitle,
  });

  final Widget? leading;

  /// Centered at y 26 (the step progress).
  final Widget? center;
  final Widget? trailing;

  /// The centered H4 title (18/700) on the baseline 34 of the bar, between the buttons.
  final String? title;
  final Color titleColor;

  /// Second right action, left of [trailing] (target x 282 to 330).
  final Widget? trailing2;

  /// T2 tab-root title (left aligned, H2), drawn in [titleColor].
  final String? largeTitle;

  static const height = 56.0;

  @override
  Widget build(BuildContext context) {
    final back = PageBackScope.maybeOf(context);
    final leading =
        this.leading ??
        (back == null
            ? null
            : TopBarButton(
                glyph: LucideGlyph.arrowLeft,
                onTap: back.onBack,
                semanticLabel: AppLocalizations.of(context).back,
              ));
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          if (title != null)
            Positioned(
              left: 64,
              right: 64,
              top: 0,
              child: Center(
                child: BaselineBox(
                  baseline: 34,
                  style: AppText.h4,
                  child: FText(
                    title!,
                    style: AppText.h4,
                    color: titleColor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    align: TextAlign.center,
                  ),
                ),
              ),
            ),
          if (largeTitle != null)
            Positioned(
              left: leading == null ? 24 : 76,
              right: trailing2 != null ? 108 : (trailing != null ? 60 : 24),
              top: 0,
              child: Semantics(
                header: true,
                child: BaselineBox(
                  baseline: 39,
                  style: AppText.h2,
                  child: FText(
                    largeTitle!,
                    style: AppText.h2,
                    color: titleColor,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          if (center != null) Positioned(left: 0, right: 0, top: 26, child: Center(child: center)),
          if (leading != null) Positioned(left: 12, top: 4, child: leading),
          if (trailing2 != null) Positioned(right: 60, top: 4, child: trailing2!),
          if (trailing != null) Positioned(right: 12, top: 4, child: trailing!),
        ],
      ),
    );
  }
}

/// How a [TopBarButton] is drawn.
enum TopBarButtonLook {
  /// 44 px frosted circle (T1), or the White 18% circle with [TopBarButton.onDark].
  glass,

  /// The icon alone (T1 second action, T2 action, T4 close).
  bare,

  /// T3 Media: a 48 px Navy 40% circle behind a White icon.
  media,
}

/// The round icon button of the TopBar (back, close, right action): a 44 px frosted circle
/// with a 24 px Navy icon, or on a dark background ([onDark]) a White 18% circle with a White
/// icon. The touch target is 48 x 48. [look] picks the bare or T3 media variants.
class TopBarButton extends StatelessWidget {
  const TopBarButton({
    super.key,
    required this.glyph,
    required this.onTap,
    required this.semanticLabel,
    this.onDark = false,
    this.look = TopBarButtonLook.glass,
    this.color,
  });

  final LucideGlyph glyph;
  final VoidCallback? onTap;
  final String semanticLabel;
  final bool onDark;
  final TopBarButtonLook look;

  /// Icon color of the bare look (Navy by default, White on dark).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final button = Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: Stack(
            children: [
              if (look == TopBarButtonLook.glass)
                Positioned(
                  left: 2,
                  top: 2,
                  width: 44,
                  height: 44,
                  child: onDark
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.white.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                          ),
                        )
                      : const Glass(radius: 22),
                ),
              if (look == TopBarButtonLook.media)
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: AppColors.navy.withValues(alpha: 0.4), shape: BoxShape.circle),
                  ),
                ),
              Positioned(
                left: 12,
                top: 12,
                child: LucideIcon(
                  glyph,
                  color: look == TopBarButtonLook.media
                      ? AppColors.white
                      : color ?? (onDark ? AppColors.white : AppColors.navy),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return glyph == LucideGlyph.arrowLeft ? PageBackControl(child: button) : button;
  }
}

/// T4, the header of a bottom sheet (`gen_00` TopBar-T4-Sheet): the H3 [title] at x 24 with its
/// line 24 px under the sheet top, and an optional bare close button whose 48 px target sits at
/// x 330, 8 px under the sheet top. Laid out from the sheet top; 54 high (the title's line ends there).
class SheetTopBar extends StatelessWidget {
  const SheetTopBar({super.key, required this.title, this.onClose, this.closeLabel});

  final String title;
  final VoidCallback? onClose;

  /// Screen reader label of the close button; required with [onClose].
  final String? closeLabel;

  static const height = 54.0;

  @override
  Widget build(BuildContext context) {
    final onClose = this.onClose;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned(
            left: 24,
            right: onClose != null ? 60 : 24,
            top: 24,
            child: Semantics(
              header: true,
              child: FText(title, style: AppText.h3, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          if (onClose != null)
            Positioned(
              right: 12,
              top: 8,
              child: TopBarButton(
                glyph: LucideGlyph.x,
                onTap: onClose,
                semanticLabel: closeLabel ?? title,
                look: TopBarButtonLook.bare,
              ),
            ),
        ],
      ),
    );
  }
}

/// The onboarding step bar: [total] bars of 20 x 5 with 6 px gaps; the current step is Blue.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, required this.total, this.semanticLabel});

  final int step;
  final int total;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final bars = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= total; i++) ...[
          if (i > 1) const SizedBox(width: 6),
          Container(
            width: 20,
            height: 5,
            decoration: BoxDecoration(
              color: i == step ? AppColors.blue : AppColors.disabledButton,
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        ],
      ],
    );
    return Semantics(label: semanticLabel, excludeSemantics: true, child: bars);
  }
}
