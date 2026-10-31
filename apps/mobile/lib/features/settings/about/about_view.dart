import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/network/app_failure.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/features/hosts/widgets/host_bits.dart';
import 'package:frndu_mobile/features/settings/about/about_controller.dart';
import 'package:frndu_mobile/features/settings/about/data/app_info_repository.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/art/art_assets.g.dart';
import 'package:frndu_mobile/shared/art/art_image.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:frndu_mobile/shared/widgets/feedback/spinner.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/layout/empty_state.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/glass.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:frndu_mobile/shared/widgets/surfaces/pill.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

/// 63 About & App Info (`s63()` in the design generator): the logo, the version and the update
/// check, the Legal and More cards, and the Company card. Everything except the version comes
/// from the API (`GET /app-info`) and the store links from `GET /config`.
class AboutView extends StatelessWidget {
  const AboutView({
    super.key,
    required this.state,
    required this.version,
    required this.buildNumber,
    required this.canRate,
    required this.toast,
    required this.onBack,
    required this.onCheckUpdate,
    required this.onUpdate,
    required this.onLegal,
    required this.onLicences,
    required this.onRate,
    required this.onCopyDiagnostic,
    required this.onRetry,
    this.scrollController,
  });

  final AboutState state;
  final String version;
  final String? buildNumber;

  /// False hides Rate Frndu (no store link in the config).
  final bool canRate;
  final String? toast;
  final VoidCallback onBack;
  final VoidCallback onCheckUpdate;
  final VoidCallback? onUpdate;
  final ValueChanged<LegalLink> onLegal;
  final VoidCallback onLicences;
  final VoidCallback onRate;
  final VoidCallback onCopyDiagnostic;
  final VoidCallback onRetry;
  final ScrollController? scrollController;

  static const _contentTop = 103.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final insets = MediaQuery.paddingOf(context);
    final toast = this.toast;
    return FrnduBackground(
      child: Stack(
        children: [
          Positioned.fill(
            top: _contentTop,
            // The content runs to the bottom edge (`page(bottom=844)`); only the top bar clips it.
            child: ClipRect(
              child: SingleChildScrollView(
                controller: scrollController,
                // Room under the Company card so the list scrolls past its end, as the frames do (Scrolled at 330).
                padding: EdgeInsets.only(bottom: 200 + insets.bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Header(version: version, buildNumber: buildNumber, update: _update(l)),
                    ...switch (state) {
                      AboutLoading() => [Semantics(label: l.aboutLoading, child: const _LoadingCards())],
                      AboutFailed(:final failure) => [_Failed(failure: failure, onRetry: onRetry)],
                      final AboutLoaded s => _content(l, s.info),
                    },
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: insets.top,
            child: FrnduTopBar(
              title: l.aboutTitle,
              leading: TopBarButton(glyph: LucideGlyph.arrowLeft, onTap: onBack, semanticLabel: l.back),
            ),
          ),
          if (toast != null)
            Positioned(
              left: 24,
              right: 24,
              bottom: insets.bottom + 24,
              child: FrnduToast(message: toast),
            ),
        ],
      ),
    );
  }

  Widget? _update(AppLocalizations l) {
    final s = state;
    if (s is! AboutLoaded) return null;
    return switch (s.update) {
      UpdateIdle() => _CheckButton(label: l.aboutCheckUpdate, onTap: onCheckUpdate),
      UpdateChecking() => Semantics(
        liveRegion: true,
        label: l.aboutChecking,
        child: Container(
          width: 150,
          height: 36,
          decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(18)),
          alignment: Alignment.center,
          child: const FrnduSpinner(color: AppColors.blue, radius: 8),
        ),
      ),
      UpdateAvailable(:final version) => Tap(
        label: l.aboutUpdateAvailable(version),
        onTap: onUpdate,
        child: FrnduPill(
          label: l.aboutUpdateAvailable(version),
          background: AppColors.coralTint,
          foreground: AppColors.coral,
          glyph: LucideGlyph.download,
          height: 36,
        ),
      ),
      UpdateLatest() => Semantics(
        liveRegion: true,
        child: FrnduPill(
          label: l.aboutLatest,
          background: AppColors.blueTint,
          foreground: AppColors.success,
          glyph: LucideGlyph.checkCircle,
          height: 36,
        ),
      ),
    };
  }

  List<Widget> _content(AppLocalizations l, AppInfo info) {
    final legal = [
      for (final doc in info.legal) _Row(label: doc.title, glyph: _legalGlyph(doc.type), onTap: () => onLegal(doc)),
      if (info.licencesUrl != null) _Row(label: l.aboutLicences, glyph: LucideGlyph.bookOpen, onTap: onLicences),
    ];
    final more = [
      if (canRate) _Row(label: l.aboutRate, glyph: LucideGlyph.star, onTap: onRate),
      _Row(label: l.aboutCopyDiagnostic, glyph: LucideGlyph.copy, onTap: onCopyDiagnostic),
    ];
    return [
      const SizedBox(height: 24),
      if (legal.isNotEmpty) ...[_Group(title: l.aboutSectionLegal, rows: legal), const SizedBox(height: 24)],
      _Group(title: l.aboutSectionMore, rows: more),
      const SizedBox(height: 24),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SectionLabel(l.aboutSectionCompany),
            KvCard(
              rowHeight: 30,
              rows: [
                KvRow(l.aboutCompany, info.companyName),
                if (info.grievanceEmail case final email?) KvRow(l.aboutGrievance, email),
                if (info.supportEmail case final email?) KvRow(l.aboutSupport, email),
              ],
            ),
          ],
        ),
      ),
    ];
  }

  static LucideGlyph _legalGlyph(String type) => switch (type) {
    'terms' => LucideGlyph.fileText,
    'privacy' => LucideGlyph.lock,
    'community_guidelines' => LucideGlyph.users,
    'refund' => LucideGlyph.receipt,
    _ => LucideGlyph.fileText,
  };
}

/// The logo (96 wide, no sparks) centered on y 175, "Frndu" on the baseline 250, the version on
/// 274, and the update control at 296 (all frame y, so 103 less inside the scroll view).
class _Header extends StatelessWidget {
  const _Header({required this.version, required this.buildNumber, required this.update});

  final String version;
  final String? buildNumber;
  final Widget? update;

  static const _top = 103.0;
  static const _logoWidth = 96.0;
  static const _wordmark = FStyle(size: 22, weight: FontWeight.w700, lineHeight: 30);
  static const _version = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    const logo = ArtAssets.logoMark;
    const scale = _logoWidth / 168;
    // The 01 asset has the sparks above the bubbles; the bubbles start 29 px (source) below its
    // top, so clipping that strip leaves the sparkless mark of `logo_mark(sparks_on=False)`.
    const sparks = 29.0 * scale;
    final build = buildNumber;
    return SizedBox(
      height: 296 + 36 - _top,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 175 + logo.dy * scale - _top + sparks,
            height: logo.height * scale - sparks,
            child: Center(
              child: ClipRect(
                child: SizedBox(
                  width: logo.width * scale,
                  height: logo.height * scale - sparks,
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    maxHeight: logo.height * scale,
                    child: SizedBox(
                      width: logo.width * scale,
                      height: logo.height * scale,
                      child: const FittedBox(child: ArtImage(logo)),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 250 - _top - _wordmark.baselineInLine,
            child: Semantics(
              header: true,
              child: FText(l.aboutAppName, style: _wordmark, align: TextAlign.center, maxLines: 1),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: 274 - _top - _version.baselineInLine,
            child: FText(
              build == null ? l.aboutVersion(version) : l.aboutVersionBuild(version, build),
              style: _version,
              align: TextAlign.center,
              maxLines: 1,
            ),
          ),
          if (update case final control?)
            Positioned(
              left: 0,
              right: 0,
              top: 296 - _top,
              height: 36,
              child: Center(child: control),
            ),
        ],
      ),
    );
  }
}

/// "Check for update": 150 x 36 White with a Border rim, 13/600 Blue label on the baseline 23.
class _CheckButton extends StatelessWidget {
  const _CheckButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  static const _style = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 19, color: AppColors.blue);

  @override
  Widget build(BuildContext context) => Tap(
    label: label,
    onTap: onTap,
    child: Container(
      width: 150,
      height: 36,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1, strokeAlign: BorderSide.strokeAlignCenter),
      ),
      child: BaselineBox(
        baseline: 23,
        style: _style,
        child: FText(label, style: _style, align: TextAlign.center, maxLines: 1),
      ),
    ),
  );
}

/// `group()`: the section label and a frosted card of 56 px menu rows.
class _Group extends StatelessWidget {
  const _Group({required this.title, required this.rows});

  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionLabel(title),
        Glass(
          radius: 20,
          shadow: false,
          child: Column(children: [for (final (i, r) in rows.indexed) r.withLast(i == rows.length - 1)]),
        ),
      ],
    ),
  );
}

/// `menu_row()`: 56 high, the 24 px icon at 16, the 15/500 label at 52, the chevron, a divider
/// from 52 to 16 before the right edge.
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.glyph, required this.onTap, this.last = false});

  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final bool last;

  _Row withLast(bool value) => _Row(label: label, glyph: glyph, onTap: onTap, last: value);

  @override
  Widget build(BuildContext context) => Tap(
    label: label,
    onTap: onTap,
    child: SizedBox(
      height: 56,
      child: Stack(
        children: [
          Positioned(left: 16, top: 16, child: LucideIcon(glyph, color: AppColors.navy)),
          Positioned(
            left: 52,
            right: 44,
            top: 0,
            child: BaselineBox(
              baseline: 33,
              style: AppText.bodyMedium,
              child: FText(label, style: AppText.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          const Positioned(
            right: 16,
            top: 18,
            child: LucideIcon(LucideGlyph.chevronRight, size: 20, color: AppColors.tertiary),
          ),
          if (!last)
            const Positioned(left: 52, right: 16, bottom: 0, height: 1, child: ColoredBox(color: AppColors.cardBorder)),
        ],
      ),
    ),
  );
}

/// `section_label()`: 14/600 Slate on the baseline 15 of a 28 px slot.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Padding(
      padding: EdgeInsets.only(bottom: 28 - 15 - (AppText.label.lineHeight - AppText.label.baselineInLine)),
      child: BaselineBox(
        baseline: 15,
        style: AppText.label,
        child: FText(text, style: AppText.label, color: AppColors.slate),
      ),
    ),
  );
}

class _LoadingCards extends StatelessWidget {
  const _LoadingCards();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(24, 24, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Skeleton(width: 60, height: 14),
        SizedBox(height: 14),
        Skeleton(height: 280, radius: 20),
        SizedBox(height: 24),
        Skeleton(width: 60, height: 14),
        SizedBox(height: 14),
        Skeleton(height: 112, radius: 20),
      ],
    ),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.failure, required this.onRetry});

  final AppFailure failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final offline = failure is NetworkFailure;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 0),
      child: Semantics(
        liveRegion: true,
        child: EmptyState(
          glyph: offline ? LucideGlyph.wifiOff : LucideGlyph.cloudOff,
          title: offline ? l.aboutOfflineTitle : l.aboutErrorTitle,
          body: offline ? l.aboutOfflineBody : l.aboutErrorBody,
          actionGap: 14,
          actions: [
            Center(
              child: SizedBox(
                width: 196,
                child: FrnduButton(label: l.aboutRetry, kind: FrnduButtonKind.secondary, onPressed: onRetry),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
