import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/phone_field.dart' show CountryFlagBox;
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// The call mode whose rate a [HostCard] shows.
enum HostCardMode { video, voice }

/// Host card (`host_card()` of the design generator), 165 x 240: frosted, photo 153 x 150
/// inset 6 with radius 20 and a soft White halo, [StatusBadge] and flag on the photo, name,
/// languages, then rating | mode + rate and a round chevron.
///
/// Every value comes from the API; [photo] null draws the missing-photo plate.
class HostCard extends StatelessWidget {
  const HostCard({
    super.key,
    required this.name,
    required this.photo,
    required this.presence,
    required this.countryCode,
    required this.languages,
    required this.rating,
    required this.mode,
    required this.rate,
    required this.onTap,
  });

  final String name;
  final ImageProvider? photo;
  final HostPresence presence;
  final String? countryCode;
  final List<String> languages;

  /// Already formatted ("4.8").
  final String rating;
  final HostCardMode mode;
  final int rate;
  final VoidCallback? onTap;

  static const width = 165.0;
  static const height = 240.0;

  static const _caption = FStyle(size: 12, weight: FontWeight.w500, lineHeight: 18);
  static const _captionStrong = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18);
  static const _name = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final langs = languages.length > 2
        ? l.hostCardLanguagesMore(languages.take(2).join(' · '), languages.length - 2)
        : languages.join(' · ');
    return Semantics(
      button: true,
      label: l.hostCardSemantics(name, StatusBadge.labelOf(l, presence), langs, rate),
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: height,
          child: CustomPaint(
            painter: const GlassPainter(radius: 24),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(left: 6, top: 6, width: 153, height: 150, child: CustomPaint(painter: _HaloPainter())),
                Positioned(
                  left: 6,
                  top: 6,
                  width: 153,
                  height: 150,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: photo == null
                        ? const ColoredBox(
                            color: AppColors.blueTint,
                            child: Center(child: LucideIcon(LucideGlyph.user, size: 40, color: AppColors.blue)),
                          )
                        : ColoredBox(
                            color: AppColors.blueTint,
                            child: Image(
                              image: photo!,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              gaplessPlayback: true,
                              errorBuilder: (_, _, _) =>
                                  const Center(child: LucideIcon(LucideGlyph.user, size: 40, color: AppColors.blue)),
                            ),
                          ),
                  ),
                ),
                Positioned(left: 14, top: 14, child: StatusBadge(presence: presence)),
                if (countryCode != null) Positioned(right: 14, top: 18, child: CountryFlagBox(isoCode: countryCode)),
                Positioned(
                  left: 12,
                  top: 156,
                  width: 141,
                  child: BaselineBox(
                    baseline: 24,
                    style: _name,
                    child: FText(
                      name,
                      style: _name,
                      color: AppColors.navy,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                Positioned(
                  left: 12,
                  top: 156,
                  width: 141,
                  child: BaselineBox(
                    baseline: 42,
                    style: _caption,
                    child: FText(
                      langs,
                      style: _caption,
                      color: AppColors.slate,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const Positioned(left: 12, top: 210, child: _FilledStar()),
                Positioned(
                  left: 32,
                  top: 210,
                  child: BaselineBox(
                    baseline: 13,
                    style: _captionStrong,
                    child: FText(rating, style: _captionStrong, color: AppColors.navy, maxLines: 1),
                  ),
                ),
                const Positioned(left: 58, top: 212, width: 1, height: 12, child: ColoredBox(color: AppColors.border)),
                Positioned(
                  left: 66,
                  top: 210,
                  child: LucideIcon(
                    mode == HostCardMode.video ? LucideGlyph.video : LucideGlyph.phone,
                    size: 16,
                    color: AppColors.slate,
                  ),
                ),
                const Positioned(
                  left: 86,
                  top: 210,
                  child: LucideIcon(LucideGlyph.gem, size: 14, color: AppColors.blue),
                ),
                Positioned(
                  left: 103,
                  top: 210,
                  child: BaselineBox(
                    baseline: 13,
                    style: _captionStrong,
                    child: FText('$rate', style: _captionStrong, color: AppColors.navy, maxLines: 1),
                  ),
                ),
                const Positioned(
                  left: width - 42,
                  top: 202,
                  child: SizedBox.square(
                    dimension: 32,
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                      child: Center(child: LucideIcon(LucideGlyph.chevronRight, size: 18, color: AppColors.blue)),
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

/// The soft White halo behind the photo (White 60%, `blur-md`).
class _HaloPainter extends CustomPainter {
  const _HaloPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      svgRRect(Offset.zero & size, 20),
      Paint()
        ..color = AppColors.white.withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, AppShadows.blurMd),
    );
  }

  @override
  bool shouldRepaint(_HaloPainter old) => false;
}

/// The rating star: Lucide star filled and stroked in Warning, 16 px.
class _FilledStar extends StatelessWidget {
  const _FilledStar();

  @override
  Widget build(BuildContext context) =>
      const SizedBox.square(dimension: 16, child: CustomPaint(painter: FilledStarPainter()));
}

/// Paints the Lucide star filled with [color] plus its 2 px outline (`RatingStars` "on").
class FilledStarPainter extends CustomPainter {
  const FilledStarPainter({this.color = AppColors.warning});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.save();
    canvas.scale(s);
    final path = LucideIcon.pathOf(LucideGlyph.star);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2 / s
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = color,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(FilledStarPainter old) => old.color != color;
}
