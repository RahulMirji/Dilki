import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/art/decor.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// `empty_state()` of the design generator, laid out from the top of the 80 px disc: a soft
/// [background] ellipse (70 x 50) behind a White disc with a 40 px [glyph] in [color], Coral
/// sparks above right, then the H4 [title] 32 px under the disc and the Body [body] 6 px lower,
/// both centred and wrapped at 300 px. [actions] follow [actionGap] below the text.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.glyph,
    required this.title,
    this.body,
    this.color = AppColors.blue,
    this.background = AppColors.blueTint,
    this.actions = const [],
    this.actionGap = 16,
  });

  final LucideGlyph glyph;
  final String title;
  final String? body;
  final Color color;
  final Color background;
  final List<Widget> actions;
  final double actionGap;

  static const double disc = 80;

  @override
  Widget build(BuildContext context) {
    final body = this.body;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ExcludeSemantics(
            child: SizedBox.square(
              dimension: disc,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 40 - 70,
                    top: 40 - 50,
                    child: SoftBlob(rx: 70, ry: 50, color: background),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                    ),
                  ),
                  Positioned(left: 20, top: 20, child: LucideIcon(glyph, size: 40, color: color)),
                  const Positioned(left: 83, top: -12, child: Sparks(color: AppColors.coral)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Center(
          child: SizedBox(
            width: 300,
            child: Semantics(
              liveRegion: true,
              child: FText(title, style: AppText.h4, align: TextAlign.center),
            ),
          ),
        ),
        if (body != null) ...[
          const SizedBox(height: 6),
          Center(
            child: SizedBox(
              width: 300,
              child: FText(body, style: AppText.body, align: TextAlign.center),
            ),
          ),
        ],
        if (actions.isNotEmpty) ...[SizedBox(height: actionGap), ...actions],
      ],
    );
  }
}
