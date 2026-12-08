import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/leaderboard_colors.dart';
import 'package:dilki_mobile/features/host_ops/leaderboard/data/leaderboard_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/art/leaderboard_art.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

/// Lightly frosted surface; the canvas colors remain visible through the fill.
class LeaderboardGlassSurface extends StatelessWidget {
  const LeaderboardGlassSurface({super.key, required this.child, this.radius = 21, this.outlined = false});
  final Widget child;
  final double radius;
  final bool outlined;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      boxShadow: [
        BoxShadow(
          color: LeaderboardColors.blue.withValues(alpha: outlined ? .14 : .04),
          blurRadius: 14,
          offset: const Offset(0, 7),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                LeaderboardColors.white.withValues(alpha: .64),
                LeaderboardColors.white.withValues(alpha: .55),
                LeaderboardColors.white.withValues(alpha: .57),
              ],
            ),
            border: Border.all(
              color: outlined ? LeaderboardColors.rim : LeaderboardColors.white.withValues(alpha: .63),
              width: outlined ? 1.2 : .8,
            ),
          ),
          child: child,
        ),
      ),
    ),
  );
}

/// Paints the blue-lavender canvas and soft corner glows from the leaderboard reference.
class LeaderboardReferenceBackdrop extends CustomPainter {
  const LeaderboardReferenceBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    const rows = [0.0, 0.1625, 0.406, 0.65, 0.813, 1.0];
    final positions = <Offset>[
      for (final y in rows)
        for (final x in [0.0, 0.5, 1.0]) Offset(x * size.width, y * size.height),
    ];
    final indices = <int>[];
    for (var y = 0; y < rows.length - 1; y++) {
      for (var x = 0; x < 2; x++) {
        final a = y * 3 + x;
        indices.addAll([a, a + 1, a + 3, a + 1, a + 4, a + 3]);
      }
    }
    canvas.drawVertices(
      ui.Vertices(ui.VertexMode.triangles, positions, colors: LeaderboardColors.backdrop, indices: indices),
      BlendMode.srcOver,
      Paint(),
    );
    _glow(canvas, Rect.fromLTWH(-size.width * 0.15, size.height * 0.08, size.width * 0.92, size.height * 0.5), [
      LeaderboardColors.white.withValues(alpha: 0.48),
      LeaderboardColors.white.withValues(alpha: 0.12),
      LeaderboardColors.white.withValues(alpha: 0),
    ]);
    _glow(canvas, Rect.fromLTWH(-size.width * 0.2, size.height * 0.63, size.width * 0.77, size.height * 0.46), [
      LeaderboardColors.glowPink.withValues(alpha: 0.38),
      LeaderboardColors.glowPink.withValues(alpha: 0.10),
      LeaderboardColors.glowPink.withValues(alpha: 0),
    ]);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = LeaderboardColors.white.withValues(alpha: 0.60);
    final topRight = Path()
      ..moveTo(size.width * 0.835, -16)
      ..cubicTo(
        size.width * 0.88,
        size.height * 0.08,
        size.width * 0.91,
        size.height * 0.1,
        size.width + 22,
        size.height * 0.13,
      );
    canvas.drawPath(topRight, arc);
    final lowerLeft = Path()
      ..moveTo(-20, size.height * 0.87)
      ..cubicTo(
        size.width * 0.08,
        size.height * 0.9,
        size.width * 0.12,
        size.height * 0.96,
        size.width * 0.18,
        size.height + 18,
      );
    canvas.drawPath(lowerLeft, arc..color = LeaderboardColors.white.withValues(alpha: 0.42));
  }

  static void _glow(Canvas canvas, Rect rect, List<Color> colors) {
    canvas.drawOval(
      rect,
      Paint()..shader = RadialGradient(colors: colors, stops: const [0, 0.58, 1]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(LeaderboardReferenceBackdrop oldDelegate) => false;
}

/// Centered title block and three-segment period control, sized from the reference frame.
class LeaderboardReferenceHeader extends StatelessWidget {
  const LeaderboardReferenceHeader({
    super.key,
    required this.period,
    required this.updatedAt,
    required this.onPeriod,
    this.disabled = false,
  });

  final LeaderboardPeriod period;
  final DateTime updatedAt;
  final ValueChanged<LeaderboardPeriod>? onPeriod;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final title = l.leaderboardHeroTitle.split(' ');
    final top = title.first;
    final earners = title.skip(1).join(' ');
    final heroStyle = FStyle(
      size: 42,
      weight: FontWeight.w700,
      lineHeight: 46,
      letterSpacing: -1.35,
      color: LeaderboardColors.ink,
    );
    final updated = l.leaderboardUpdated(
      DateFormat.Hm(
        Localizations.localeOf(context).toLanguageTag(),
      ).format(updatedAt.toUtc().add(const Duration(hours: 5, minutes: 30))),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 0),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const _LaurelSprig(right: false),
            const SizedBox(width: 8),
            FText(
              l.leaderboardTitle.toUpperCase(),
              style: const FStyle(
                size: 13,
                weight: FontWeight.w700,
                lineHeight: 18,
                letterSpacing: 3.4,
                color: LeaderboardColors.blue,
              ),
              maxLines: 1,
              semanticsLabel: l.leaderboardTitle,
            ),
            const SizedBox(width: 8),
            const _LaurelSprig(right: true),
          ],
        ),
        const SizedBox(height: 7),
        FText.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$top ',
                style: heroStyle.textStyle(text: top, color: LeaderboardColors.ink),
              ),
              TextSpan(
                text: earners,
                style: TextStyle(
                  foreground: Paint()
                    ..shader = const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [LeaderboardColors.blueLight, LeaderboardColors.blue, LeaderboardColors.blueDeep],
                      stops: [0, 0.46, 1],
                    ).createShader(const Rect.fromLTWH(0, 0, 220, 48)),
                ),
              ),
            ],
          ),
          style: heroStyle,
          align: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          semanticsLabel: l.leaderboardHeroTitle,
        ),
        const SizedBox(height: 0),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: FText(
            l.leaderboardSubtitle,
            style: const FStyle(size: 14.4, weight: FontWeight.w500, lineHeight: 22, color: LeaderboardColors.slate),
            align: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            semanticsLabel: '${l.leaderboardSubtitle} $updated',
          ),
        ),
        const SizedBox(height: 15),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: _PeriodSelector(period: period, disabled: disabled, onPeriod: onPeriod),
        ),
        const SizedBox(height: 7),
      ],
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({required this.period, required this.disabled, required this.onPeriod});

  final LeaderboardPeriod period;
  final bool disabled;
  final ValueChanged<LeaderboardPeriod>? onPeriod;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: LeaderboardColors.white.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: LeaderboardColors.white.withValues(alpha: 0.82), width: 1),
        boxShadow: [
          BoxShadow(color: LeaderboardColors.blue.withValues(alpha: 0.09), blurRadius: 18, offset: const Offset(0, 7)),
        ],
      ),
      child: Row(
        children: [
          for (final choice in LeaderboardPeriod.values)
            Expanded(
              flex: switch (choice) {
                LeaderboardPeriod.daily => 105,
                LeaderboardPeriod.weekly => 110,
                LeaderboardPeriod.monthly => 116,
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: _PeriodOption(
                  label: switch (choice) {
                    LeaderboardPeriod.daily => l.leaderboardDaily,
                    LeaderboardPeriod.weekly => l.leaderboardWeekly,
                    LeaderboardPeriod.monthly => l.leaderboardMonthly,
                  },
                  selected: choice == period,
                  disabled: disabled,
                  onTap: onPeriod == null || disabled ? null : () => onPeriod!(choice),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PeriodOption extends StatelessWidget {
  const _PeriodOption({required this.label, required this.selected, required this.disabled, required this.onTap});

  final String label;
  final bool selected, disabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      enabled: !disabled,
      label: label,
      onTap: onTap,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            height: 38,
            decoration: BoxDecoration(
              gradient: selected
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [LeaderboardColors.blueLight, LeaderboardColors.blue, LeaderboardColors.blueDeep],
                      stops: [0, 0.46, 1],
                    )
                  : null,
              color: selected ? null : LeaderboardColors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(22),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: LeaderboardColors.blue.withValues(alpha: 0.25),
                        blurRadius: 11,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : const [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LucideIcon(
                  LucideGlyph.calendar,
                  size: 17,
                  color: selected ? LeaderboardColors.white : LeaderboardColors.blue,
                  strokeWidth: 1.8,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: FText(
                    label,
                    style: const FStyle(
                      size: 14,
                      weight: FontWeight.w600,
                      lineHeight: 20,
                      color: LeaderboardColors.ink,
                    ),
                    color: selected ? LeaderboardColors.white : LeaderboardColors.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    align: TextAlign.center,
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

class _LaurelSprig extends StatelessWidget {
  const _LaurelSprig({required this.right});
  final bool right;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(14, 26), painter: _LaurelSprigPainter(right));
}

class _LaurelSprigPainter extends CustomPainter {
  const _LaurelSprigPainter(this.right);
  final bool right;

  @override
  void paint(Canvas canvas, Size size) {
    if (right) {
      canvas.translate(size.width, 0);
      canvas.scale(-1, 1);
    }
    canvas.scale(size.width / 28, size.height / 48);
    _paintLaurelHalf(canvas, LeaderboardColors.blue);
  }

  @override
  bool shouldRepaint(_LaurelSprigPainter oldDelegate) => right != oldDelegate.right;
}

void _paintLaurelHalf(Canvas canvas, Color color) {
  final stem = Path()
    ..moveTo(25, 45)
    ..cubicTo(7, 39, 3, 19, 16, 4);
  canvas.drawPath(
    stem,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .55
      ..color = color,
  );
  const leaves = [
    (21.0, 43.0, 15.0, 43.0),
    (17.0, 40.0, 11.0, 39.0),
    (13.0, 36.0, 7.0, 33.0),
    (10.0, 31.0, 4.0, 27.0),
    (8.0, 25.0, 3.0, 20.0),
    (8.0, 19.0, 4.0, 14.0),
    (9.0, 14.0, 7.0, 8.0),
    (12.0, 9.0, 12.0, 3.0),
    (16.0, 5.0, 18.0, 0.0),
    (19.0, 42.0, 20.0, 36.0),
    (14.0, 37.0, 16.0, 31.0),
    (11.0, 31.0, 13.0, 25.0),
    (9.0, 25.0, 13.0, 19.0),
    (9.0, 19.0, 14.0, 14.0),
    (11.0, 13.0, 16.0, 9.0),
  ];
  for (final (x, y, tx, ty) in leaves) {
    final start = Offset(x, y), end = Offset(tx, ty), delta = end - start;
    final normal = Offset(-delta.dy, delta.dx) / delta.distance * 1.7;
    final a = start + delta * .35, b = start + delta * .72;
    final leaf = Path()
      ..moveTo(x, y)
      ..cubicTo(a.dx + normal.dx, a.dy + normal.dy, b.dx + normal.dx, b.dy + normal.dy, tx, ty)
      ..cubicTo(b.dx - normal.dx, b.dy - normal.dy, a.dx - normal.dx, a.dy - normal.dy, x, y);
    canvas.drawPath(leaf, Paint()..color = color);
  }
}

/// Sprite crop for the ImageGen silver, gold, and bronze crowns.
class LeaderboardCrownSprite extends StatelessWidget {
  const LeaderboardCrownSprite({super.key, required this.index, required this.size});

  /// Source strip order: silver, gold, bronze.
  final int index;
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: Image.asset(
      LeaderboardArt.crowns,
      width: size,
      height: size,
      fit: BoxFit.cover,
      alignment: Alignment(index.toDouble() - 1, 0),
      filterQuality: FilterQuality.high,
      cacheWidth: (size * 3 * MediaQuery.devicePixelRatioOf(context)).round(),
    ),
  );
}

/// Avatar medallion with an outer white rim and soft reference glow.
class LeaderboardRankAvatar extends StatelessWidget {
  const LeaderboardRankAvatar({super.key, required this.size, this.image});

  final double size;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) => CustomPaint(
    foregroundPainter: const _AvatarRimPainter(),
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            LeaderboardColors.white.withValues(alpha: .86),
            LeaderboardColors.white.withValues(alpha: .29),
            LeaderboardColors.lavender.withValues(alpha: .60),
            LeaderboardColors.white.withValues(alpha: .87),
          ],
          stops: const [0, .32, .73, 1],
        ),
        border: Border.all(color: LeaderboardColors.white.withValues(alpha: .9), width: 1.3),
        boxShadow: [
          BoxShadow(color: LeaderboardColors.blue.withValues(alpha: .14), blurRadius: 5, offset: const Offset(1, 4)),
          BoxShadow(color: LeaderboardColors.white.withValues(alpha: .7), blurRadius: 5, offset: const Offset(-2, -1)),
        ],
      ),
      child: ClipOval(
        child: image == null
            ? _fallback()
            : Padding(
                padding: const EdgeInsets.all(1.3),
                child: ClipOval(
                  child: Image(
                    image: image!,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    gaplessPlayback: true,
                    errorBuilder: (context, error, stackTrace) => _fallback(),
                  ),
                ),
              ),
      ),
    ),
  );

  Widget _fallback() => Center(
    child: LucideIcon(LucideGlyph.user, size: size * .43, color: LeaderboardColors.blue),
  );
}

class _AvatarRimPainter extends CustomPainter {
  const _AvatarRimPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(.8);
    canvas.drawCircle(
      rect.center,
      rect.width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            LeaderboardColors.avatarRim.withValues(alpha: .68),
            LeaderboardColors.white,
            LeaderboardColors.white,
          ],
          stops: const [0, .48, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_AvatarRimPainter oldDelegate) => false;
}

/// Soft elliptical halo and orbit arcs behind the three podium places.
class LeaderboardPodiumOrbitPainter extends CustomPainter {
  const LeaderboardPodiumOrbitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final halo = Rect.fromCenter(center: Offset(size.width / 2, 100), width: size.width * .69, height: 215);
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            LeaderboardColors.white.withValues(alpha: .90),
            LeaderboardColors.glowPink.withValues(alpha: .17),
            LeaderboardColors.white.withValues(alpha: 0),
          ],
          stops: const [0, .5, 1],
        ).createShader(halo),
    );
    final ring = Rect.fromLTWH(size.width * .21, 18, size.width * .58, size.width * .58);
    canvas.drawOval(
      ring,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = LeaderboardColors.white.withValues(alpha: .68)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5),
    );
    canvas.drawArc(
      ring,
      -math.pi,
      math.pi * 1.10,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .8
        ..color = LeaderboardColors.white.withValues(alpha: .30),
    );
    final orbit = Rect.fromLTWH(-61, 34, size.width + 122, 380);
    canvas.drawArc(
      orbit,
      math.pi,
      math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9
        ..color = LeaderboardColors.white.withValues(alpha: .58),
    );
    for (final (x, y, r) in [
      (size.width * .37, 20.0, 1.6),
      (size.width * .67, 58.0, 1.1),
      (size.width * .29, 28.0, 1.0),
      (size.width * .76, 104.0, .8),
    ]) {
      canvas.drawCircle(
        Offset(x, y),
        r * 3.5,
        Paint()
          ..color = LeaderboardColors.white.withValues(alpha: .64)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      canvas.drawCircle(Offset(x, y), r, Paint()..color = LeaderboardColors.white);
    }
  }

  @override
  bool shouldRepaint(LeaderboardPodiumOrbitPainter oldDelegate) => false;
}

/// Gold or white laurel branches around the podium rank.
class LeaderboardLaurelNumber extends StatelessWidget {
  const LeaderboardLaurelNumber({super.key, required this.number, required this.color, required this.textColor});

  final int number;
  final Color color, textColor;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 52,
    height: 48,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(top: 3, bottom: 3, child: CustomPaint(painter: _PodiumLaurelPainter(color))),
        Center(
          child: FText(
            '$number',
            style: const FStyle(size: 28, weight: FontWeight.w700, lineHeight: 34, color: LeaderboardColors.white),
            color: textColor,
            align: TextAlign.center,
          ),
        ),
      ],
    ),
  );
}

class _PodiumLaurelPainter extends CustomPainter {
  const _PodiumLaurelPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 56, size.height / 48);
    _paintLaurelHalf(canvas, color);
    canvas.translate(56, 0);
    canvas.scale(-1, 1);
    _paintLaurelHalf(canvas, color);
  }

  @override
  bool shouldRepaint(_PodiumLaurelPainter oldDelegate) => color != oldDelegate.color;
}

/// Samples each shaded podium column from one shared transparent ImageGen asset.
/// Separate source rectangles retain the animated height and live rank labels.
class LeaderboardStageArtwork extends StatelessWidget {
  const LeaderboardStageArtwork({super.key, required this.slot});
  final int slot;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxHeight <= 0 || constraints.maxWidth <= 0) return const SizedBox.shrink();
      final source = switch (slot) {
        1 => const Rect.fromLTRB(636, 70, 1287, 800),
        2 => const Rect.fromLTRB(31, 249, 636, 800),
        _ => const Rect.fromLTRB(1286, 302, 1894, 800),
      };
      final scaleX = constraints.maxWidth / source.width;
      final scaleY = constraints.maxHeight / source.height;
      final width = 1926 * scaleX, height = 816 * scaleY;
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: width,
          maxWidth: width,
          minHeight: height,
          maxHeight: height,
          child: Transform.translate(
            offset: Offset(-source.left * scaleX, -source.top * scaleY),
            child: Image.asset(
              LeaderboardArt.podium,
              width: width,
              height: height,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.high,
            ),
          ),
        ),
      );
    },
  );
}
