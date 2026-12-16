import 'dart:ui' as ui;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/hosts/data/hosts_models.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/phone_field.dart' show CountryFlagBox;
import 'package:dilki_mobile/shared/widgets/navigation/back_scope.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/pill.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// 16 Host Profile, drawn from its inputs: the gallery, the profile panel (stats, bio,
/// languages, rates) scrolling to the bottom edge under the call bar, and the media
/// buttons. Right-side buttons and the toast are placed from the right and bottom edges.
class HostProfileView extends StatelessWidget {
  const HostProfileView({
    super.key,
    required this.state,
    required this.online,
    required this.scrollController,
    required this.photoOf,
    required this.onBack,
    required this.onFavorite,
    required this.onMore,
    required this.onPlayIntro,
    required this.onReadMore,
    required this.onMessage,
    required this.onCall,
    required this.onRetry,
    this.preview = false,
  });

  final bool preview;
  final HostProfileState state;
  final bool online;
  final ScrollController scrollController;
  final ImageProvider? Function(String url) photoOf;
  final VoidCallback onBack;
  final VoidCallback onFavorite;
  final VoidCallback onMore;
  final VoidCallback onPlayIntro;
  final VoidCallback onReadMore;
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
    final cooldown = state.retrySeconds > 0
        ? l.hostsProfileRetryAfter(formatCountdown(Duration(seconds: state.retrySeconds)))
        : null;
    if (load is ProfileFailed) {
      return DilkiBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: PageBackControl(
                    child: _MediaButton(glyph: LucideGlyph.arrowLeft, label: l.hostsBack, onTap: onBack),
                  ),
                ),
              ),
              Expanded(
                child: FailureStateRegion(
                  child: FailureStateCard(
                    title: l.hostsProfileLoadFailedTitle,
                    failure: load.failure,
                    fallbackBody: l.hostsProfileError,
                    online: online,
                    retrySeconds: state.retrySeconds,
                    busy: state.refreshing,
                    onRetry: onRetry,
                    retryLabel: l.hostsTryAgain,
                    onBack: onBack,
                    backLabel: l.hostsBack,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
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
            child: NavigationContent(
              topHeight: 103,
              bottomNavigation: false,
              controller: scrollController,
              child: profile == null
                  ? const _LoadingContent()
                  : SingleChildScrollView(
                      controller: scrollController,
                      // The frames scroll the profile 360 px though it ends at the rate cards
                      // (`clip_group` over a Cream sheet that runs to y 2000); the trailing room
                      // keeps that scroll position reachable and the rate cards clear of the bar
                      // (360 below the bar's top, plus the 122 of the bar it scrolls behind).
                      padding: const EdgeInsets.only(bottom: 360 + 844 - barTop),
                      child: _Content(
                        profile: profile,
                        bioExpanded: state.bioExpanded,
                        photoOf: photoOf,
                        onPlayIntro: onPlayIntro,
                        onReadMore: onReadMore,
                      ),
                    ),
            ),
          ),
          if (!preview && profile != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: _Bar(
                profile: profile,
                callsAllowed: online && !state.presenceUncertain && cooldown == null && !state.refreshing,
                onMessage: onMessage,
                onCall: onCall,
              ),
            ),
          Positioned(
            left: 12,
            top: 51,
            child: PageBackControl(
              child: _MediaButton(glyph: LucideGlyph.arrowLeft, label: l.hostsBack, onTap: onBack),
            ),
          ),
          if (!preview)
            Positioned(
              right: 390 - 282 - 48,
              top: 51,
              child: _MediaButton(
                glyph: LucideGlyph.heart,
                label: l.hostsFavorite,
                // Q2: favourites stay unavailable even if an older service advertises support.
                selected: false,
                onTap: null,
              ),
            ),
          if (!preview)
            Positioned(
              right: 390 - 330 - 48,
              top: 51,
              child: _MediaButton(
                glyph: LucideGlyph.moreVertical,
                label: l.hostsMore,
                onTap: profile == null ? null : onMore,
              ),
            ),
          if (state.failure != null || !online || state.presenceUncertain)
            Positioned(
              left: 24,
              right: 24,
              top: 111,
              child: state.failure != null
                  ? ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
                      child: SingleChildScrollView(
                        child: FailureStateCard(
                          title: l.hostsProfileRefreshFailedTitle,
                          failure: state.failure,
                          online: online,
                          retrySeconds: state.retrySeconds,
                          busy: state.refreshing,
                          compact: true,
                          onRetry: onRetry,
                          retryLabel: l.hostsTryAgain,
                        ),
                      ),
                    )
                  : PersistentBanner(
                      message: !online ? l.offlineBanner : l.dashReconnectingBody,
                      variant: !online ? BannerVariant.offline : BannerVariant.warning,
                    ),
            ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: _toastBottom,
              child: DilkiToast(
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
    return DilkiSheet(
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
  Widget build(BuildContext context) {
    if (glyph == LucideGlyph.moreVertical) {
      return RevealAction(
        label: label,
        icon: LucideIcon(glyph, color: onTap == null ? AppColors.tertiary : AppColors.white),
        onTap: onTap,
        decoration: BoxDecoration(
          color: onTap == null
              ? AppColors.disabledButton.withValues(alpha: 0.8)
              : AppColors.navy.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(24),
        ),
        labelStyle: AppText.label.textStyle(color: AppColors.white, text: label),
      );
    }
    return Tap(
      label: label,
      onTap: onTap,
      selected: glyph == LucideGlyph.heart ? selected : null,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: onTap == null
              ? AppColors.disabledButton.withValues(alpha: 0.8)
              : AppColors.navy.withValues(alpha: 0.4),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: selected
            ? const SizedBox.square(dimension: 24, child: CustomPaint(painter: _FilledHeartPainter()))
            : LucideIcon(glyph, color: onTap == null ? AppColors.tertiary : AppColors.white),
      ),
    );
  }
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
    required this.photoOf,
    required this.onPlayIntro,
    required this.onReadMore,
  });

  final HostProfile profile;
  final bool bioExpanded;
  final ImageProvider? Function(String url) photoOf;
  final VoidCallback onPlayIntro;
  final VoidCallback onReadMore;

  static const _nameStyle = AppText.h2;
  static const _value = FStyle(size: 18, weight: FontWeight.w700, lineHeight: 26);
  static const _rate = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);
  static const _modeTitle = FStyle(size: 15, weight: FontWeight.w600, lineHeight: 22);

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
                child: DilkiPill(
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
                    if (p.followers != null || p.talkHours != null) ...[const SizedBox(height: 16), _stats(l)],
                    if (p.bio.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      InPlaceSize(
                        child: _Bio(
                          text: p.bio,
                          expanded: bioExpanded,
                          readMore: l.hostsReadMore,
                          onReadMore: onReadMore,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Wrap(spacing: 8, runSpacing: 8, children: [for (final lang in p.languages) _ReadonlyChip(lang)]),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: _ModeCard(
                            title: l.hostsVoice,
                            glyph: LucideGlyph.phone,
                            rate: p.voiceRate,
                            nonBillable: p.nonBillableVoice,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _ModeCard(
                            title: l.hostsVideo,
                            glyph: LucideGlyph.video,
                            rate: p.videoRate,
                            nonBillable: p.nonBillableVideo,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _header(AppLocalizations l) => SizedBox(
    height: 40,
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
      ],
    ),
  );

  Widget _facts(AppLocalizations l) {
    Widget slot(double width, Widget child) => SizedBox(width: width, child: child);
    Widget caption(String s) => LineText(s, style: AppText.caption, baseline: 14);
    final location = profile.state ?? profile.countryName;
    return SizedBox(
      height: 18,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (profile.age != null) ...[
            const LucideIcon(LucideGlyph.user, size: 18, color: AppColors.slate),
            const SizedBox(width: 6),
            slot(32, caption('${profile.age}')),
          ],
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: profile.state != null
                ? const LucideIcon(LucideGlyph.mapPin, size: 16, color: AppColors.slate)
                : CountryFlagBox(isoCode: profile.countryCode),
          ),
          const SizedBox(width: 6),
          Expanded(child: caption(location)),
          const SizedBox(width: 8),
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
            if (profile.followers != null)
              column(
                const LucideIcon(LucideGlyph.users, size: 18, color: AppColors.blue),
                profile.followers!,
                l.hostsFollowersLabel,
              ),
            if (profile.followers != null && profile.talkHours != null)
              Container(width: 1, height: 40, color: AppColors.border),
            if (profile.talkHours != null)
              column(
                const LucideIcon(LucideGlyph.clock, size: 18, color: AppColors.slate),
                l.hostsTalkHours(profile.talkHours!),
                l.hostsTalkTime,
              ),
          ],
        ),
      ),
    );
  }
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
  const _ModeCard({required this.title, required this.glyph, required this.rate, this.nonBillable = false});

  final String title;
  final LucideGlyph glyph;
  final int? rate;
  final bool nonBillable;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final rate = this.rate;
    final off = rate == null && !nonBillable;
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
            else if (nonBillable)
              Positioned(
                left: 16,
                right: 8,
                top: 0,
                child: LineText(l.callNonBillable, style: AppText.caption, baseline: 66),
              )
            else ...[
              const Positioned(left: 16, top: 52, child: LucideIcon(LucideGlyph.gem, size: 18, color: AppColors.blue)),
              Positioned(
                left: 40,
                right: 8,
                top: 0,
                child: LineText(l.hostsRatePerMin(rate!), style: _Content._rate, baseline: 67),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The frosted call bar: Message, Voice and Video; the busy/offline line above it.
class _Bar extends StatelessWidget {
  const _Bar({required this.profile, required this.callsAllowed, required this.onMessage, required this.onCall});

  final HostProfile? profile;
  final VoidCallback? onMessage;
  final ValueChanged<CallMode>? onCall;
  final bool callsAllowed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = profile;
    final unavailable = !callsAllowed || p == null || p.status != HostStatus.online;
    // The buttons sit on the page, no band behind them; the profile scrolls on under them.
    final bar = Container(
      height: 122,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      alignment: Alignment.topCenter,
      child: Row(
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
    );
    if (p == null || p.status == HostStatus.online) return bar;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The note sits on a small frosted pill: the profile scrolls on under the bar, so bare
        // text would land on the rate cards.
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

  Widget _callButton(String label, LucideGlyph glyph, CallMode mode, int? rate, bool unavailable) {
    final p = profile;
    final enabled =
        p != null &&
        !unavailable &&
        (rate != null || (mode == CallMode.voice ? p.nonBillableVoice : p.nonBillableVideo));
    return DilkiButton(label: label, iconLeft: glyph, onPressed: enabled ? () => onCall?.call(mode) : null);
  }
}
