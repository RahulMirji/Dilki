import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/home_colors.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_card.dart' show FilledStarPainter;
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/icons/diamond_icon.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Full-width discovery portrait with a fading navy scrim, overlaid host details,
/// language chips and call controls. The inset frame follows the approved feed mockup.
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
    this.height,
    this.frameInset = _inset,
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

  /// The feed may shorten the card to keep two portraits above the floating controls.
  final double? height;

  /// Space between the glass frame and photograph; home uses the slimmer approved frame.
  final double frameInset;

  static const designWidth = 342.0;
  static const _inset = 8.0;

  /// The approved portrait container is approximately 81% as tall as its width.
  static double photoHeight(double width) => (width - 2 * _inset) * 0.81;

  /// The photograph contains all details, with only the narrow frame outside it.
  static double heightFor(double width) => 2 * _inset + photoHeight(width);

  static const _name = FStyle(size: 23, weight: FontWeight.w700, lineHeight: 30);
  static const _chip = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 18);
  static const _button = FStyle(size: 17, weight: FontWeight.w700, lineHeight: 23);
  static const _price = FStyle(size: 13, weight: FontWeight.w400, lineHeight: 17);
  static const _actionHeight = 48.0;
  static const _actionRadius = 14.0;
  static const _messageWidth = 52.0;
  static const _rating = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final status = StatusBadge.labelOf(l, presence);
    final langs = languages.join(' · ');
    final state = this.state;
    final score = rating ?? followers;
    final scaler = MediaQuery.textScalerOf(context);
    final actionHeight = math.max(_actionHeight, scaler.scale(23) + scaler.scale(17) + 8);
    final chipHeight = math.max(26.0, scaler.scale(18) + 8);
    final label = state == null
        ? l.homeCardSemantics(name, status, langs, score ?? status)
        : l.homeCardSemanticsWithState(name, status, state, langs, score ?? status);
    return LayoutBuilder(
      builder: (context, constraints) => RepaintBoundary(
        child: SizedBox(
          height: height ?? heightFor(constraints.maxWidth),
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
                      child: Padding(
                        padding: EdgeInsets.all(frameInset),
                        child: _Photo(photo: photo),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: frameInset + 10,
                top: frameInset + 10,
                child: StatusBadge(presence: presence),
              ),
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
                left: 18,
                right: 18,
                bottom: 17,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: onTap,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: FText(
                            age != null ? '$name, $age' : name,
                            style: _name,
                            color: AppColors.white,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: SizedBox(
                        height: chipHeight,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            if (state != null) _Chip(text: state, glyph: LucideGlyph.mapPin),
                            for (final lang in languages) _Chip(text: lang, glyph: LucideGlyph.languages),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: actionHeight,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _CallButton(
                              glyph: LucideGlyph.phone,
                              text: l.homeCardVoice,
                              rate: voiceRate == null ? null : l.homeCardRate(voiceRate!),
                              label: l.homeCardVoiceCall(name),
                              onTap: onVoice,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _CallButton(
                              glyph: LucideGlyph.video,
                              text: l.homeCardVideo,
                              rate: videoRate == null ? null : l.homeCardRate(videoRate!),
                              label: l.homeCardVideoCall(name),
                              onTap: onVideo,
                            ),
                          ),
                          const SizedBox(width: 8),
                          _MessageButton(label: l.homeCardMessage(name), onTap: onMessage, size: actionHeight),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.photo});

  final ImageProvider? photo;

  static const _missing = Center(child: LucideIcon(LucideGlyph.user, size: 48, color: AppColors.blue));

  @override
  Widget build(BuildContext context) => ClipRRect(
    key: const ValueKey('host-card-photo'),
    borderRadius: BorderRadius.circular(20),
    child: ColoredBox(
      color: AppColors.blueTint,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (photo == null)
            _missing
          else ...[
            ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 16, sigmaY: 16, tileMode: ui.TileMode.clamp),
              child: Image(
                image: photo!,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => _missing,
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                // The uploaded avatar is square. Its edges blend into a matching backdrop,
                // keeping the full head clear rather than enlarging it into a landscape crop.
                final compactScale = math.min(1.0, constraints.maxHeight / 280);
                final side = math.min(constraints.maxWidth, constraints.maxHeight) * compactScale;
                return Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox.square(
                    dimension: side,
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) => LinearGradient(
                        colors: [
                          AppColors.white.withValues(alpha: 0),
                          AppColors.white,
                          AppColors.white,
                          AppColors.white.withValues(alpha: 0),
                        ],
                        stops: const [0, 0.12, 0.88, 1],
                      ).createShader(bounds),
                      child: Image(
                        image: photo!,
                        fit: BoxFit.contain,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => _missing,
                      ),
                    ),
                  ),
                );
              },
            ),
            IgnorePointer(
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (bounds) => LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.white.withValues(alpha: 0), AppColors.white.withValues(alpha: 0), AppColors.white],
                  stops: const [0, 0.48, 1],
                ).createShader(bounds),
                child: ImageFiltered(
                  imageFilter: ui.ImageFilter.blur(sigmaX: 7, sigmaY: 7, tileMode: ui.TileMode.clamp),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compactScale = math.min(1.0, constraints.maxHeight / 280);
                      final side = math.min(constraints.maxWidth, constraints.maxHeight) * compactScale;
                      return Align(
                        alignment: Alignment.topCenter,
                        child: SizedBox.square(
                          dimension: side,
                          child: Image(
                            image: photo!,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                            errorBuilder: (_, _, _) => _missing,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.navy.withValues(alpha: 0),
                    AppColors.navy.withValues(alpha: 0),
                    AppColors.navy.withValues(alpha: 0.45),
                    AppColors.navy.withValues(alpha: 0.96),
                    AppColors.navy,
                  ],
                  stops: const [0, 0.42, 0.66, 0.92, 1],
                ),
              ),
            ),
          ),
        ],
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

/// Translucent outlined pill over the portrait, with a white optional location glyph.
class _Chip extends StatelessWidget {
  const _Chip({required this.text, this.glyph});

  final String text;
  final LucideGlyph? glyph;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: AppColors.white.withValues(alpha: 0.04),
        border: Border.all(color: AppColors.white.withValues(alpha: 0.38)),
      ),
      child: SizedBox(
        height: 26,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (glyph != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 4, 0),
                child: LucideIcon(glyph!, size: 14, color: AppColors.white),
              )
            else
              const SizedBox(width: 12),
            BaselineBox(
              baseline: 18,
              style: HostListCard._chip,
              child: FText(text, style: HostListCard._chip, color: AppColors.white, maxLines: 1),
            ),
            const SizedBox(width: 12),
          ],
        ),
      ),
    ),
  );
}

/// A compact blue message button with its own tap target at the end of the call row.
class _MessageButton extends StatelessWidget {
  const _MessageButton({required this.label, required this.onTap, required this.size});

  final String label;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Semantics(
      button: true,
      label: label,
      onTap: onTap,
      enabled: on,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: HostListCard._messageWidth,
          height: size,
          child: CustomPaint(
            painter: _CallFill(on: on),
            child: Center(
              child: LucideIcon(
                LucideGlyph.messageCircle,
                size: 26,
                color: AppColors.white.withValues(alpha: on ? 1 : 0.60),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A call button over the portrait: blue when available, frosted navy when disabled.
/// The mode glyph precedes the bold label and its separate gem + rate line.
class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.glyph,
    required this.text,
    required this.rate,
    required this.label,
    required this.onTap,
  });

  final LucideGlyph glyph;
  final String text;

  /// The API-backed price, shown with a gem below [text] when available.
  final String? rate;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    final accent = AppColors.white.withValues(alpha: on ? 1 : 0.60);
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
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 112;
              return Padding(
                padding: EdgeInsets.only(left: compact ? 8 : 16, right: compact ? 8 : 10),
                child: Row(
                  children: [
                    LucideIcon(glyph, size: compact ? 22 : 24, color: accent),
                    SizedBox(width: compact ? 6 : 12),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: AlignmentDirectional.centerStart,
                            child: FText(text, style: HostListCard._button, color: accent, maxLines: 1),
                          ),
                          if (rate != null)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Opacity(opacity: on ? 1 : 0.60, child: const DiamondIcon(size: 15)),
                                  const SizedBox(width: 4),
                                  FText(rate!, style: HostListCard._price, color: accent, maxLines: 1),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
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
    final rr = svgRRect(rect, HostListCard._actionRadius);
    if (!on) {
      canvas.drawRRect(rr, Paint()..color = AppColors.white.withValues(alpha: 0.17));
      return;
    }
    paintSvgShadow(canvas, rr, const SvgShadow(dy: 4, sigma: 3, color: HomeColors.actionShadow, opacity: 0.35));
    canvas.drawRRect(
      rr,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            HomeColors.actionTop,
            HomeColors.actionUpper,
            HomeColors.actionMiddle,
            HomeColors.actionBlue,
            HomeColors.actionBlue,
          ],
          stops: [0, 0.2, 0.4, 0.6, 1],
        ).createShader(rect),
    );
    canvas.drawRRect(
      rr.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [HomeColors.actionRimTop, HomeColors.actionRimBottom],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_CallFill old) => old.on != on;
}
