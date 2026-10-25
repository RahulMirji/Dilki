import 'package:flutter/widgets.dart';

import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Inline message (`err_msg()`): a 20 px icon and Notice text at 500, never color alone.
/// The text block starts 28 px after the icon's left edge; the icon sits 0.5 px above the
/// first line box so it is centered on it.
class InlineMessage extends StatelessWidget {
  const InlineMessage({
    super.key,
    required this.message,
    this.color = AppColors.error,
    this.glyph = LucideGlyph.alertCircle,
    this.shrinkWrap = false,
  });

  final String message;
  final Color color;
  final LucideGlyph glyph;

  /// Size to the text instead of filling the width (used when the message is centered).
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context) {
    final text = FText(message, style: AppText.notice, color: color, weight: FontWeight.w500);
    return Semantics(
      liveRegion: true,
      label: message,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.translate(
            offset: const Offset(0, -0.5),
            child: LucideIcon(glyph, size: 20, color: color),
          ),
          const SizedBox(width: 8),
          if (shrinkWrap) Flexible(child: text) else Expanded(child: text),
        ],
      ),
    );
  }
}
