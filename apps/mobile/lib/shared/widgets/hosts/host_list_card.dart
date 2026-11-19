import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/hosts/host_card.dart' show FilledStarPainter;
import 'package:frndu_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// Full-width host card of 13 (`host_list_card()` of the design generator), top to bottom in
/// one frosted card: the photo across the card (inset 8, radius 20, 326 x 180 at 342 wide,
/// the height follows the width) with the [StatusBadge] top left and the rating pill top
/// right; the name; outlined chips for the Indian [state] and each language (they scroll
/// sideways when they overflow); then one row of two equal Blue call buttons, voice and video,
/// each with its rate, and a square message button on the right.
///
/// A call button is dimmed and does nothing when [onVoice] / [onVideo] is null (the mode is
/// off or the host cannot take a call now). Every value comes from the API; [photo] null draws
/// the missing-photo plate and [state] null leaves its chip out.
class HostListCard extends StatelessWidget {
  const HostListCard({
    super.key,
    required this.name,
    required this.photo,
    required this.presence,
    required this.state,
    this.age,
    this.followers,
    required this.languages,
    this.rating,
    required this.voiceRate,
    required this.videoRate,
    required this.onTap,
    required this.onVoice,
    required this.onVideo,
    required this.onMessage,
  });

  final String name;
  final ImageProvider? photo;
  final HostPresence presence;
  final String? state;
  final int? age;
  final String? followers;
  final List<String> languages;

  /// Optional rating (omitted in Q1 when followers are displayed).
  final String? rating;
  final int? voiceRate;
  final int? videoRate;
  final VoidCallback? onTap;
  final VoidCallback? onVoice;
  final VoidCallback? onVideo;
  final VoidCallback? onMessage;

  static const designWidth = 342.0;
  static const _inset = 8.0;

  /// Photo height over its width (180 / 326 at the design width).
  static const _photoAspect = 180 / 326;

  /// Everything under the photo: name row, chips, call buttons and the bottom inset.
  static const _below = 172.0;

  static double photoHeight(double width) => (width - 2 * _inset) * _photoAspect;

  /// The card's height at [width] (360 at the design width).
  static double heightFor(double width) => _inset + photoHeight(width) + _below;

  static const _name = FStyle(size: 20, weight: FontWeight.w700, lineHeight: 28);
  static const _chip = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 18);
  static const _button = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20);
  static const _rating = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final status = StatusBadge.labelOf(l, presence);
    final langs = languages.join(' · ');
    final state = this.state;
    final score = rating ?? followers;
    final label = state == null
        ? l.homeCardSemantics(name, status, langs, score ?? status)
        : l.homeCardSemanticsWithState(name, status, state, langs, score ?? status);
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth;
        final photoH = photoHeight(w);
        final nameTop = _inset + photoH + 8; // the 48 px name row
        final chipsTop = nameTop + 56;
        final buttonsTop = chipsTop + 32 + 12;
        return SizedBox(
          height: heightFor(w),
          child: Stack(
            children: [
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: label,
                  onTap: onTap,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTap,
                    child: CustomPaint(
                      painter: const GlassPainter(radius: 24),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: _inset,
                            right: _inset,
                            top: _inset,
                            height: photoH,
                            child: _Photo(photo: photo),
                          ),
                          Positioned(left: 16, top: 16, child: StatusBadge(presence: presence)),
                          Positioned(
                            right: 16,
                            top: 16,
                            child: followers != null
                                ? _FollowersPill(followers: followers!)
                                : rating != null
                                ? _RatingPill(rating: rating!)
                                : const SizedBox.shrink(),
                          ),
                          Positioned(
                            left: 16,
                            right: 16,
                            top: nameTop,
                            child: BaselineBox(
                              baseline: 31,
                              style: _name,
                              child: FText(
                                age != null ? '$name, $age' : name,
                                style: _name,
                                color: AppColors.navy,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            top: chipsTop,
                            height: 32,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              children: [
                                if (state != null) _Chip(text: state, glyph: LucideGlyph.mapPin),
                                for (final lang in languages) _Chip(text: lang),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: buttonsTop,
                height: 48,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _CallButton(
                        glyph: LucideGlyph.phone,
                        text: voiceRate == null ? l.homeCardVoice : l.homeCardRate(voiceRate!),
                        gem: voiceRate != null,
                        label: l.homeCardVoiceCall(name),
                        onTap: onVoice,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _CallButton(
                        glyph: LucideGlyph.video,
                        text: videoRate == null ? l.homeCardVideo : l.homeCardRate(videoRate!),
                        gem: videoRate != null,
                        label: l.homeCardVideoCall(name),
                        onTap: onVideo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _MessageButton(label: l.homeCardMessage(name), onTap: onMessage),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.photo});

  final ImageProvider? photo;

  static const _missing = Center(child: LucideIcon(LucideGlyph.user, size: 48, color: AppColors.blue));

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: ColoredBox(
      color: AppColors.blueTint,
      child: photo == null
          ? _missing
          : Image(
              image: photo!,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _missing,
            ),
    ),
  );
}

/// Star + rating on White 90% (the [StatusBadge] surface), 24 px tall.
class _RatingPill extends StatelessWidget {
  const _RatingPill({required this.rating});

  final String rating;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _PillPainter(),
    child: SizedBox(
      height: 24,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 5, 4, 0),
            child: SizedBox.square(dimension: 14, child: CustomPaint(painter: FilledStarPainter())),
          ),
          BaselineBox(
            baseline: 16,
            style: HostListCard._rating,
            child: FText(rating, style: HostListCard._rating, color: AppColors.navy, maxLines: 1),
          ),
          const SizedBox(width: 8),
        ],
      ),
    ),
  );
}

/// Followers on White 90% (the [StatusBadge] surface), 24 px tall.
class _FollowersPill extends StatelessWidget {
  const _FollowersPill({required this.followers});

  final String followers;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _PillPainter(),
    child: SizedBox(
      height: 24,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(8, 5, 4, 0),
            child: SizedBox.square(
              dimension: 14,
              child: Center(child: LucideIcon(LucideGlyph.users, size: 14, color: AppColors.blue)),
            ),
          ),
          BaselineBox(
            baseline: 16,
            style: HostListCard._rating,
            child: FText(followers, style: HostListCard._rating, color: AppColors.navy, maxLines: 1),
          ),
          const SizedBox(width: 8),
        ],
      ),
    ),
  );
}

class _PillPainter extends CustomPainter {
  const _PillPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, size.height / 2);
    paintSvgShadow(canvas, rr, AppShadows.small, alpha: 0.9);
    canvas.drawRRect(rr, Paint()..color = AppColors.white.withValues(alpha: 0.9));
  }

  @override
  bool shouldRepaint(_PillPainter old) => false;
}

/// Outlined pill, 32 px: 1 px Border outline, Navy 13/500, an optional Blue glyph first.
class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.glyph});

  final String text;
  final LucideGlyph? glyph;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 32,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (glyph != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 9, 4, 0),
                child: LucideIcon(glyph!, size: 14, color: AppColors.blue),
              )
            else
              const SizedBox(width: 12),
            BaselineBox(
              baseline: 21,
              style: HostListCard._chip,
              child: FText(text, style: HostListCard._chip, color: AppColors.navy, maxLines: 1),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    ),
  );
}

/// 48 px square (radius 16) Navy button with the White message glyph, at the end of the call row.
class _MessageButton extends StatelessWidget {
  const _MessageButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: 48,
          child: CustomPaint(
            painter: _CallFill(on: on),
            child: Center(
              child: LucideIcon(
                LucideGlyph.messageCircle,
                size: 20,
                color: on ? AppColors.white : AppColors.disabledText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A call button, 48 px, radius 16: the `g-blue` gradient with the gem + rate on the left and the
/// mode glyph on the right, all White; Card Border with Disabled Text when [onTap] is null.
class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.glyph,
    required this.text,
    required this.gem,
    required this.label,
    required this.onTap,
  });

  final LucideGlyph glyph;
  final String text;

  /// Draw the gem before [text] (the text is a rate).
  final bool gem;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final accent = on ? AppColors.white : AppColors.disabledText;
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          painter: _CallFill(on: on),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(width: 14),
              if (gem)
                Padding(
                  padding: const EdgeInsets.only(top: 16, right: 6),
                  child: LucideIcon(LucideGlyph.gem, size: 16, color: accent),
                ),
              Expanded(
                child: BaselineBox(
                  baseline: 29,
                  style: HostListCard._button,
                  child: FText(
                    text,
                    style: HostListCard._button,
                    color: accent,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 15, left: 6, right: 14),
                child: LucideIcon(glyph, size: 18, color: accent),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CallFill extends CustomPainter {
  const _CallFill({required this.on});

  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rr = svgRRect(rect, 16);
    if (!on) {
      canvas.drawRRect(rr, Paint()..color = AppColors.cardBorder);
      return;
    }
    canvas.drawRRect(rr, Paint()..shader = AppGradients.blue.shader(rect));
  }

  @override
  bool shouldRepaint(_CallFill old) => old.on != on;
}
