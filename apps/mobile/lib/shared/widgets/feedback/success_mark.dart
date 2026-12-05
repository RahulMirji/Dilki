import 'dart:async';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/widgets.dart';

/// The onboarding completion badge, shared by successful product states.
class SuccessMark extends StatefulWidget {
  const SuccessMark({super.key, this.size = 112, this.animate = true, this.badgeKey, this.opacity = 1});

  final double size;
  final bool animate;
  final Key? badgeKey;
  final double opacity;

  @override
  State<SuccessMark> createState() => _SuccessMarkState();
}

class _SuccessMarkState extends State<SuccessMark> with SingleTickerProviderStateMixin {
  late final _entry = AnimationController(vsync: this, duration: const Duration(milliseconds: 550));
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.animate || MediaQuery.disableAnimationsOf(context)) {
      _entry.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      unawaited(_entry.forward());
    }
  }

  @override
  void dispose() {
    _entry.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: _entry,
      builder: (context, _) => Transform.scale(
        scale: widget.animate ? 0.86 + 0.14 * Curves.easeOutBack.transform(_entry.value) : 1,
        child: SizedBox.square(
          dimension: widget.size,
          child: DecoratedBox(
            key: widget.badgeKey,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.success),
            child: Opacity(
              opacity: widget.opacity * _entry.value,
              child: Center(
                child: LucideIcon(
                  LucideGlyph.check,
                  color: AppColors.white,
                  size: widget.size * 120 / 176,
                  strokeWidth: (widget.size * 10 / 176).clamp(2.0, 10.0),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
