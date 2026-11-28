import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_card.dart' show FilledStarPainter;
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

// Small pieces of 14 and 16 that have no shared component yet (feature-private).

HostPresence presenceOf(HostStatus s) => switch (s) {
  HostStatus.online => HostPresence.online,
  HostStatus.busy => HostPresence.busy,
  HostStatus.offline => HostPresence.offline,
};

/// A text line at an explicit baseline from its top (`t1()`): a [BaselineBox] with one line.
class LineText extends StatelessWidget {
  const LineText(this.text, {super.key, required this.style, required this.baseline, this.color, this.align});

  final String text;
  final FStyle style;
  final double baseline;
  final Color? color;
  final TextAlign? align;

  @override
  Widget build(BuildContext context) => BaselineBox(
    baseline: baseline,
    style: style,
    child: FText(
      text,
      style: style,
      color: color,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      align: align ?? TextAlign.start,
    ),
  );
}

/// A tappable area of at least 48 x 48 with its action in semantics.
class Tap extends StatelessWidget {
  const Tap({super.key, required this.label, required this.onTap, required this.child, this.selected});

  final String label;
  final VoidCallback? onTap;
  final Widget child;
  final bool? selected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onTap != null,
    selected: selected,
    label: label,
    onTap: onTap,
    excludeSemantics: true,
    child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: child),
  );
}

/// SegmentedTabs (`seg_tabs()`): frosted 48 high track, the active segment White with `sh-sm`.
class SegmentedTabs<T> extends StatelessWidget {
  const SegmentedTabs({super.key, required this.items, required this.selected, required this.onSelect});

  final List<(T, String)> items;
  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Glass(
        radius: 24,
        shadow: false,
        opacity: 0.5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (final (value, label) in items)
                Expanded(
                  child: Tap(
                    label: label,
                    selected: value == selected,
                    onTap: () => onSelect(value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: CustomPaint(
                        painter: value == selected ? const _SegmentPainter() : null,
                        child: SizedBox.expand(
                          child: LineText(
                            label,
                            style: AppText.label,
                            baseline: 25,
                            color: value == selected ? AppColors.blue : AppColors.slate,
                            align: TextAlign.center,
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
    );
  }
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, size.height / 2);
    paintSvgShadow(canvas, rr, AppShadows.small);
    canvas.drawRRect(rr, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_SegmentPainter oldDelegate) => false;
}

/// A host photo; Blue Tint with a 40 px user icon when there is none.
class HostPhoto extends StatelessWidget {
  const HostPhoto({super.key, required this.image, this.iconSize = 40});

  final ImageProvider? image;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final image = this.image;
    if (image == null) {
      return ColoredBox(
        color: AppColors.blueTint,
        child: Center(
          child: LucideIcon(LucideGlyph.user, size: iconSize, color: AppColors.blue),
        ),
      );
    }
    return ColoredBox(
      color: AppColors.coralTint,
      child: Image(
        image: image,
        fit: BoxFit.cover,
        alignment: Alignment.topCenter,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => HostPhoto(image: null, iconSize: iconSize),
      ),
    );
  }
}

/// RatingStars: [value] filled Warning stars, the rest Tertiary outlines.
class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.value, required this.size, required this.gap});

  final int value;
  final double size;
  final double gap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < 5; i++) ...[
        if (i > 0) SizedBox(width: gap),
        SizedBox.square(
          dimension: size,
          child: i < value
              ? const CustomPaint(painter: FilledStarPainter())
              : LucideIcon(LucideGlyph.star, size: size, color: AppColors.tertiary),
        ),
      ],
    ],
  );
}

/// `empty_state()` laid out from its circle center [center] in a 390 wide column: a Blue Tint
/// blob, a White 80 px circle with the 40 px icon, Coral sparks, an H4 title 72 below the
/// center and an optional body.
class HostsEmptyState extends StatelessWidget {
  const HostsEmptyState({super.key, required this.glyph, required this.title, this.body, required this.center});

  final LucideGlyph glyph;
  final String title;
  final String? body;
  final double center;

  @override
  Widget build(BuildContext context) {
    final body = this.body;
    return SizedBox(
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: center - 50,
            child: const Center(child: SoftBlob(rx: 70, ry: 50, color: AppColors.blueTint)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: center - 40,
            child: Center(
              child: Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: LucideIcon(glyph, size: 40, color: AppColors.blue),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: center - 52,
            child: const Center(
              child: Padding(
                padding: EdgeInsets.only(left: 86),
                child: SizedBox(width: 0, height: 0, child: Sparks(color: AppColors.coral)),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.only(top: center + 72),
            child: Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FText(title, style: AppText.h4, align: TextAlign.center),
                    if (body != null) ...[
                      const SizedBox(height: 6),
                      FText(body, style: AppText.body, align: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
