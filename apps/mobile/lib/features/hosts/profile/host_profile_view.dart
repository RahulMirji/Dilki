import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/hosts/data/hosts_models.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:frndu_mobile/features/hosts/widgets/host_bits.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/buttons/link_row.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/phone_field.dart' show CountryFlagBox;
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/pill.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 16 Host Profile, drawn from its inputs: the gallery, the profile panel (stats, bio,
/// languages, rates, reviews) scrolling to the bottom edge under the call bar, and the media
/// buttons. Right-side buttons and the toast are placed from the right and bottom edges.
class HostProfileView extends StatelessWidget {
  const HostProfileView({
    super.key,
    required this.state,
    required this.online,
    required this.now,
    required this.scrollController,
    required this.photoOf,
    required this.onBack,
    required this.onFavorite,
    required this.onMore,
    required this.onPlayIntro,
    required this.onReadMore,
    required this.onShowMoreReviews,
    required this.onMessage,
    required this.onCall,
    required this.onRetry,
  });

  final HostProfileState state;
  final bool online;
  final DateTime now;
  final ScrollController scrollController;
  final ImageProvider? Function(String url) photoOf;
  final VoidCallback onBack;
  final VoidCallback onFavorite;
  final VoidCallback onMore;
  final VoidCallback onPlayIntro;
  final VoidCallback onReadMore;
  final VoidCallback onShowMoreReviews;
  final VoidCallback onMessage;
  final ValueChanged<CallMode> onCall;
  final VoidCallback onRetry;

  static const barTop = 722.0;

  /// The toast's top in the frame (y 666), kept as its distance to the bottom edge.
  static const _toastBottom = 844.0 - 666 - 48;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final load = state.load;
    final profile = load is ProfileReady ? load.profile : null;
    final toast = state.toast;
    return ColoredBox(
      color: AppColors.cream,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            // Both run to the bottom edge, behind the transparent call bar (`hp_body`).
            bottom: 0,
            child: profile == null
                ? const _LoadingContent()
                : SingleChildScrollView(
                    controller: scrollController,
                    // The frames scroll the profile up to 640 px even when it ends early
                    // (`clip_group` over a Cream sheet that runs to y 2000); the trailing room
                    // keeps those scroll positions reachable and the last section clear of the bar
                    // (360 below the bar's top, plus the 122 of the bar it scrolls behind).
                    padding: const EdgeInsets.only(bottom: 360 + 844 - barTop),
                    child: _Content(
                      profile: profile,
                      bioExpanded: state.bioExpanded,
                      now: now,
                      photoOf: photoOf,
                      onPlayIntro: onPlayIntro,
                      onReadMore: onReadMore,
                      onShowMoreReviews: onShowMoreReviews,
                    ),
                  ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: load is ProfileFailed
                ? _Bar.retry(label: l.hostsTryAgain, onRetry: onRetry)
                : _Bar(profile: profile, onMessage: onMessage, onCall: onCall),
          ),
          Positioned(
            left: 12,
            top: 51,
            child: _MediaButton(glyph: LucideGlyph.arrowLeft, label: l.hostsBack, onTap: onBack),
          ),
          Positioned(
            right: 390 - 282 - 48,
            top: 51,
            child: _MediaButton(
              glyph: LucideGlyph.heart,
              label: l.hostsFavorite,
              selected: profile?.favorite ?? false,
              onTap: profile == null ? null : onFavorite,
            ),
          ),
          Positioned(
            right: 390 - 330 - 48,
            top: 51,
            child: _MediaButton(
              glyph: LucideGlyph.moreVertical,
              label: l.hostsMore,
              onTap: profile == null ? null : onMore,
            ),
          ),
          if (load is ProfileFailed)
            Positioned(
              left: 24,
              right: 24,
              top: 456,
              child: PersistentBanner(message: l.hostsProfileError, variant: BannerVariant.error),
            ),
          if (!online)
            Positioned(
              left: 24,
              right: 24,
              top: 111,
              child: PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
            ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: _toastBottom,
              child: FrnduToast(
                message: switch (toast) {
                  ProfileToast.chatOff => l.hostsChatOff,
                  ProfileToast.lowBalance => l.hostsRechargeToCall,
                },
                glyph: switch (toast) {
                  ProfileToast.chatOff => LucideGlyph.info,
                  ProfileToast.lowBalance => LucideGlyph.gem,
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// The overflow sheet of 16 (Report, Block → 39).
class HostOverflowSheet extends StatelessWidget {
  const HostOverflowSheet({super.key, required this.onReport, required this.onBlock});

  final VoidCallback onReport;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget row(String label, LucideGlyph glyph, Color color, VoidCallback onTap) => Tap(
      label: label,
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 24, top: 16),
              child: LucideIcon(glyph, color: color),
            ),
            const SizedBox(width: 12),
            LineText(label, style: AppText.bodyMedium, baseline: 33, color: color),
          ],
        ),
      ),
    );
    return FrnduSheet(
      child: Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 58),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            row(l.hostsReport, LucideGlyph.flag, AppColors.navy, onReport),
            row(l.hostsBlock, LucideGlyph.userX, AppColors.error, onBlock),
          ],
        ),
      ),
    );
  }
}

class _MediaButton extends StatelessWidget {
  const _MediaButton({required this.glyph, required this.label, required this.onTap, this.selected = false});

  final LucideGlyph glyph;
  final String label;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Tap(
    label: label,
    onTap: onTap,
    selected: glyph == LucideGlyph.heart ? selected : null,
    child: Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(color: AppColors.navy.withValues(alpha: 0.4), shape: BoxShape.circle),
      alignment: Alignment.center,
      child: selected
          ? const SizedBox.square(dimension: 24, child: CustomPaint(painter: _FilledHeartPainter()))
          : LucideIcon(glyph, color: AppColors.white),
    ),
  );
}

class _FilledHeartPainter extends CustomPainter {
  const _FilledHeartPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = LucideIcon.pathOf(LucideGlyph.heart);
    canvas.drawPath(path, Paint()..color = AppColors.coral);
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..color = AppColors.coral,
    );
  }

  @override
  bool shouldRepaint(_FilledHeartPainter oldDelegate) => false;
}

/// The Cream panel from y 416 with its blurred Blue and Coral clouds.
class _PanelPainter extends CustomPainter {
  const _PanelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final panel = RRect.fromRectAndCorners(
      Rect.fromLTWH(0, 416, size.width, size.height - 416),
      topLeft: const Radius.circular(24),
      topRight: const Radius.circular(24),
    );
    canvas.drawRRect(panel, Paint()..color = AppColors.cream);
    final blur = Paint()
      ..imageFilter = ui.ImageFilter.blur(
        sigmaX: AppShadows.blurXl,
        sigmaY: AppShadows.blurXl,
        tileMode: TileMode.decal,
      );
    canvas.saveLayer(Rect.fromLTWH(-200, 300, size.width + 400, size.height), blur);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width - 10, 520), width: 180, height: 220),
      Paint()..color = AppColors.blue.withValues(alpha: 0.27),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 1100), width: 220, height: 280),
      Paint()..color = AppColors.coral.withValues(alpha: 0.21),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PanelPainter oldDelegate) => false;
}

class _LoadingContent extends StatelessWidget {
  const _LoadingContent();

  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      Positioned(left: 0, right: 0, top: 0, height: 440, child: ColoredBox(color: AppColors.skeleton)),
      Positioned(
        left: 0,
        right: 0,
        top: 416,
        bottom: 0,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
        ),
      ),
      Positioned(left: 24, top: 456, child: Skeleton(width: 160, height: 24)),
      Positioned(left: 24, top: 492, child: Skeleton(width: 100, height: 12)),
      Positioned(left: 24, right: 24, top: 528, child: Skeleton(height: 72, radius: 16)),
      Positioned(left: 24, right: 24, top: 624, child: Skeleton(height: 14)),
      Positioned(left: 24, top: 646, child: Skeleton(width: 300, height: 14)),
    ],
  );
}

class _Content extends StatelessWidget {
  const _Content({
    required this.profile,
    required this.bioExpanded,
    required this.now,
    required this.photoOf,
    required this.onPlayIntro,
    required this.onReadMore,
    required this.onShowMoreReviews,
  });

  final HostProfile profile;
  final bool bioExpanded;
  final DateTime now;
  final ImageProvider? Function(String url) photoOf;
  final VoidCallback onPlayIntro;
  final VoidCallback onReadMore;
  final VoidCallback onShowMoreReviews;

  static const _nameStyle = AppText.h2;
  static const _value = FStyle(size: 18, weight: FontWeight.w700, lineHeight: 26);
  static const _rate = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);
  static const _modeTitle = FStyle(size: 15, weight: FontWeight.w600, lineHeight: 22);
  static const _average = FStyle(size: 32, weight: FontWeight.w700, lineHeight: 40, letterSpacing: -0.6);
  static const _barLabel = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = profile;
    return Stack(
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          height: 440,
          child: _Gallery(profile: p, photoOf: photoOf),
        ),
        const Positioned.fill(child: CustomPaint(painter: _PanelPainter())),
        if (p.introUrl != null)
          Positioned(
            left: 24,
            top: 356,
            child: Tap(
              label: l.hostsPlayIntro,
              onTap: onPlayIntro,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: FrnduPill(
                  label: l.hostsPlayIntro,
                  background: AppColors.navy,
                  foreground: AppColors.white,
                  glyph: LucideGlyph.play,
                  opacity: 0.4,
                ),
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 440, bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(l),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    _facts(l),
                    const SizedBox(height: 16),
                    _stats(l),
                    const SizedBox(height: 24),
                    _Bio(text: p.bio, expanded: bioExpanded, readMore: l.hostsReadMore, onReadMore: onReadMore),
                    const SizedBox(height: 16),
                    Wrap(spacing: 8, runSpacing: 8, children: [for (final lang in p.languages) _ReadonlyChip(lang)]),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeCard(title: l.hostsVoice, glyph: LucideGlyph.phone, rate: p.voiceRate),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModeCard(title: l.hostsVideo, glyph: LucideGlyph.video, rate: p.videoRate),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(height: 38, child: LineText(l.hostsReviews, style: AppText.h4, baseline: 19)),
                  ],
                ),
              ),
              if (p.reviews.isEmpty)
                SizedBox(
                  height: 200,
                  child: HostsEmptyState(
                    glyph: LucideGlyph.star,
                    title: l.hostsNoReviewsTitle,
                    body: l.hostsNoReviewsBody(p.name),
                    center: 70,
                  ),
                )
              else ...[
                Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: _summary(l)),
                for (final r in p.reviews) _ReviewTile(review: r, ago: _ago(l, r.createdAt)),
                if (p.reviewsCursor != null) LinkRow(label: l.hostsShowMore, onTap: onShowMoreReviews),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _ago(AppLocalizations l, DateTime at) {
    final days = now.difference(at).inDays;
    if (days < 1) return l.hostsToday;
    if (days < 7) return l.hostsDaysAgo(days);
    return l.hostsWeeksAgo(days ~/ 7);
  }

  Widget _header(AppLocalizations l) => SizedBox(
    height: 64,
    child: Stack(
      children: [
        Positioned(
          left: 24,
          right: 120,
          top: 0,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(child: LineText(profile.name, style: _nameStyle, baseline: 26)),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: LucideIcon(LucideGlyph.badgeCheck, color: AppColors.blue),
              ),
            ],
          ),
        ),
        Positioned(right: 24, top: 6, child: StatusBadge(presence: presenceOf(profile.status))),
        Positioned(
          left: 24,
          right: 24,
          top: 0,
          child: LineText(l.hostsHostId(profile.publicId), style: AppText.caption, baseline: 52),
        ),
      ],
    ),
  );

  Widget _facts(AppLocalizations l) {
    Widget slot(double width, Widget child) => SizedBox(width: width, child: child);
    Widget caption(String s) => LineText(s, style: AppText.caption, baseline: 14);
    return SizedBox(
      height: 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LucideIcon(LucideGlyph.user, size: 18, color: AppColors.slate),
          const SizedBox(width: 6),
          slot(32, caption('${profile.age}')),
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: CountryFlagBox(isoCode: profile.countryCode),
          ),
          const SizedBox(width: 6),
          slot(58, caption(profile.countryName)),
          const LucideIcon(LucideGlyph.languages, size: 18, color: AppColors.slate),
          const SizedBox(width: 6),
          Flexible(child: caption(l.hostsLanguagesCount(profile.languages.length))),
        ],
      ),
    );
  }

  Widget _stats(AppLocalizations l) {
    // Icon and value start 30 and 8 px left of the column's center (x 109 / 280 in the frame).
    Widget column(Widget icon, String value, String caption) => Expanded(
      child: LayoutBuilder(
        builder: (context, c) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(left: c.maxWidth / 2 - 30.25, top: 16, child: icon),
            Positioned(
              left: c.maxWidth / 2 - 8.25,
              right: 0,
              top: 0,
              child: LineText(value, style: _value, baseline: 32),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LineText(caption, style: AppText.caption, baseline: 56, align: TextAlign.center),
            ),
          ],
        ),
      ),
    );
    return SizedBox(
      height: 72,
      child: Glass(
        radius: 20,
        child: Row(
          children: [
            column(
              const LucideIcon(LucideGlyph.star, size: 18, color: AppColors.warning),
              profile.rating.toStringAsFixed(1),
              l.hostsReviewsInBrackets(profile.reviewCount),
            ),
            Container(width: 1, height: 40, color: AppColors.border),
            column(
              const LucideIcon(LucideGlyph.clock, size: 18, color: AppColors.slate),
              l.hostsTalkHours(profile.talkHours),
              l.hostsTalkTime,
            ),
          ],
        ),
      ),
    );
  }

  Widget _summary(AppLocalizations l) {
    final total = profile.ratingCounts.fold<int>(0, (a, b) => a + b);
    return SizedBox(
      height: 120,
      child: Stack(
        children: [
          LineText(profile.rating.toStringAsFixed(1), style: _average, baseline: 40),
          Positioned(left: 0, top: 52, child: StarRow(value: profile.rating.round(), size: 16, gap: 4)),
          LineText(l.hostsReviewsTotal(profile.reviewCount), style: AppText.caption, baseline: 92),
          for (final (i, count) in profile.ratingCounts.indexed)
            Positioned(
              left: 116,
              right: 0,
              top: 4.0 + i * 18,
              height: 18,
              child: Stack(
                children: [
                  LineText('${5 - i}', style: _barLabel, baseline: 11),
                  Positioned(
                    left: 16,
                    right: 40,
                    top: 3,
                    height: 8,
                    child: _RatingBar(share: total == 0 ? 0 : count / total),
                  ),
                  Positioned(right: 0, top: 0, child: LineText('$count', style: AppText.caption, baseline: 11)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.share});

  final double share;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: AppColors.skeleton, borderRadius: BorderRadius.circular(4)),
    child: Align(
      alignment: Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: share,
        heightFactor: 1,
        child: DecoratedBox(
          decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(4)),
        ),
      ),
    ),
  );
}

class _Gallery extends StatefulWidget {
  const _Gallery({required this.profile, required this.photoOf});

  final HostProfile profile;
  final ImageProvider? Function(String url) photoOf;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final photos = widget.profile.photos;
    if (photos.isEmpty) return const HostPhoto(image: null);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView(
          onPageChanged: (i) => setState(() => _page = i),
          children: [for (final url in photos) HostPhoto(image: widget.photoOf(url))],
        ),
        if (photos.length > 1)
          Positioned(
            left: 0,
            right: 0,
            top: 396,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < photos.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: i == _page ? 1 : 0.5),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Bio extends StatelessWidget {
  const _Bio({required this.text, required this.expanded, required this.readMore, required this.onReadMore});

  final String text;
  final bool expanded;
  final String readMore;
  final VoidCallback onReadMore;

  /// A bio longer than three lines gets Read more; the preview shows up to four lines, as the
  /// frames draw it (three wrapped lines plus the ellipsis that spills onto a fourth).
  static const _collapsedLines = 4;

  @override
  Widget build(BuildContext context) {
    if (expanded) return FText(text, style: AppText.body);
    // 14 px narrower than the column (328 of the frame's 342): the generator breaks lines with
    // estimated glyph widths, real glyphs need the narrower box to break on the same words.
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: SizedBox(
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, c) {
            final tp = TextPainter(
              text: TextSpan(text: text, style: AppText.body.textStyle()),
              strutStyle: AppText.body.strut,
              maxLines: 3,
              textDirection: TextDirection.ltr,
              textScaler: MediaQuery.textScalerOf(context),
            )..layout(maxWidth: c.maxWidth);
            final more = tp.didExceedMaxLines;
            tp.dispose();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FText(text, style: AppText.body, maxLines: _collapsedLines, overflow: TextOverflow.ellipsis),
                if (more)
                  Tap(
                    label: readMore,
                    onTap: onReadMore,
                    child: SizedBox(
                      height: 28,
                      child: LineText(readMore, style: AppText.label, baseline: 18, color: AppColors.blue),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ReadonlyChip extends StatelessWidget {
  const _ReadonlyChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(20)),
    child: LineText(label, style: AppText.label, baseline: 25),
  );
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.title, required this.glyph, required this.rate});

  final String title;
  final LucideGlyph glyph;
  final int? rate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rate = this.rate;
    final off = rate == null;
    return SizedBox(
      height: 88,
      child: Glass(
        radius: 20,
        child: Stack(
          children: [
            Positioned(
              left: 16,
              top: 16,
              child: LucideIcon(glyph, color: off ? AppColors.disabledText : AppColors.blue),
            ),
            Positioned(
              left: 48,
              right: 8,
              top: 0,
              child: LineText(
                title,
                style: _Content._modeTitle,
                baseline: 33,
                color: off ? AppColors.disabledText : AppColors.navy,
              ),
            ),
            if (off)
              Positioned(
                left: 16,
                right: 8,
                top: 0,
                child: LineText(
                  l.hostsModeNotAvailable,
                  style: AppText.caption,
                  baseline: 66,
                  color: AppColors.disabledText,
                ),
              )
            else ...[
              const Positioned(left: 16, top: 52, child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue)),
              Positioned(
                left: 40,
                right: 8,
                top: 0,
                child: LineText(l.hostsRatePerMin(rate), style: _Content._rate, baseline: 67),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.ago});

  final HostReview review;
  final String ago;

  static const _avatarLetter = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22, color: AppColors.blue);

  @override
  Widget build(BuildContext context) {
    final initial = review.author.isEmpty ? '' : review.author.characters.first.toUpperCase();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
            child: Glass(
              radius: 20,
              shadow: false,
              child: LineText(initial, style: _avatarLetter, baseline: 25.8, align: TextAlign.center),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 46,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        right: 90,
                        top: 0,
                        child: LineText(review.author, style: AppText.bodyMedium, baseline: 16),
                      ),
                      Positioned(right: 0, top: 0, child: LineText(ago, style: AppText.caption, baseline: 16)),
                      Positioned(left: 0, top: 24, child: StarRow(value: review.rating, size: 14, gap: 3)),
                    ],
                  ),
                ),
                FText(review.text, style: AppText.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The frosted call bar: Message, Voice and Video; the busy/offline line above it.
class _Bar extends StatelessWidget {
  const _Bar({required this.profile, required this.onMessage, required this.onCall})
    : retryLabel = null,
      onRetry = null;

  const _Bar.retry({required String label, required VoidCallback this.onRetry})
    : retryLabel = label,
      profile = null,
      onMessage = null,
      onCall = null;

  final HostProfile? profile;
  final VoidCallback? onMessage;
  final ValueChanged<CallMode>? onCall;
  final String? retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = profile;
    final unavailable = p != null && p.status != HostStatus.online;
    final retryLabel = this.retryLabel;
    // The buttons sit on the page, no band behind them; the profile scrolls on under them.
    final bar = Container(
      height: 122,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      alignment: Alignment.topCenter,
      child: _withRetry(
        retryLabel,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Tap(
              label: l.hostsMessage,
              onTap: onMessage,
              child: SizedBox.square(
                dimension: 56,
                child: Glass(
                  radius: 28,
                  child: Center(
                    child: LucideIcon(
                      LucideGlyph.messageCircle,
                      color: p != null && !p.chatEnabled ? AppColors.disabledText : AppColors.blue,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: _callButton(l.hostsVoice, LucideGlyph.phone, CallMode.voice, p?.voiceRate, unavailable)),
            const SizedBox(width: 12),
            Expanded(child: _callButton(l.hostsVideo, LucideGlyph.video, CallMode.video, p?.videoRate, unavailable)),
          ],
        ),
      ),
    );
    if (p == null || !unavailable) return bar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The note sits on a small frosted pill: the profile scrolls on under the bar, so bare
        // text would land on the reviews.
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Center(
            child: SizedBox(
              height: 24,
              child: Glass(
                radius: 12,
                shadow: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: LineText(
                    p.status == HostStatus.busy ? l.hostsBusyNow(p.name) : l.hostsOfflineNow,
                    style: AppText.caption,
                    baseline: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
        bar,
      ],
    );
  }

  /// Error: the frame draws the Try again button over the (inert) bar (`gen_16` Error).
  Widget _withRetry(String? label, Widget row) {
    if (label == null) return row;
    return Stack(
      children: [
        IgnorePointer(child: ExcludeSemantics(child: row)),
        FrnduButton(label: label, kind: FrnduButtonKind.secondary, onPressed: onRetry),
      ],
    );
  }

  Widget _callButton(String label, LucideGlyph glyph, CallMode mode, int? rate, bool unavailable) {
    final p = profile;
    // While loading the buttons look ready but do nothing (the frames draw them enabled).
    final enabled = p == null || (!unavailable && rate != null);
    return FrnduButton(
      label: label,
      iconLeft: glyph,
      onPressed: enabled ? () => p == null ? null : onCall?.call(mode) : null,
    );
  }
}
