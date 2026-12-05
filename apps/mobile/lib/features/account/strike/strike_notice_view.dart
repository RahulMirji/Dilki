import 'dart:ui' as ui;

import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/account/strike/data/strike_models.dart';
import 'package:dilki_mobile/features/account/strike/strike_notice_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/decor.dart';
import 'package:dilki_mobile/shared/widgets/art/icon_hero.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/status_pill.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/action_area.dart';
import 'package:dilki_mobile/shared/widgets/layout/under_action_area.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/kv_card.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// 57 Strike Notice, drawn from its state (see `StrikeNoticeScreen` for the wiring).
/// Positions follow `s57()` of the design generator: the hero (or the blurred thumbnail) 77 px
/// under the safe area, the actions at the bottom; the content scrolls on short screens.
class StrikeNoticeView extends StatelessWidget {
  const StrikeNoticeView({
    super.key,
    required this.state,
    required this.thumbnail,
    required this.onAcknowledge,
    required this.onGuidelines,
    required this.onAppeal,
    required this.onRetry,
  });

  final StrikeNoticeState state;

  /// The flagged content (from `thumbnail_url`), shown blurred instead of the hero.
  final ImageProvider? thumbnail;
  final VoidCallback onAcknowledge;
  final VoidCallback onGuidelines;

  /// Opens the support page; null hides the appeal link (the config has no support link).
  final VoidCallback? onAppeal;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    if (s is StrikeLoading || s is StrikeCleared) {
      return DilkiBackground(
        child: Center(
          child: Semantics(
            label: l.strikeLoading,
            child: const DilkiSpinner(color: AppColors.blue),
          ),
        ),
      );
    }
    return DilkiBackground(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: MediaQuery.paddingOf(context).top),
          // The content runs on behind the actions to the bottom edge, ending 24 px above them.
          Expanded(
            child: UnderActionArea(
              gap: 0,
              actions: ActionArea(
                children: s is StrikeShown
                    ? [
                        DilkiButton(
                          label: l.strikeAcknowledge,
                          onPressed:
                              s.failure == null ||
                                  FailureMessage.kindOf(s.failure) == FailureKind.cancelled ||
                                  FailureMessage.resolve(l, failure: s.failure, title: l.genericError).retryable
                              ? onAcknowledge
                              : null,
                          loading: s.acknowledging,
                        ),
                        LinkRow(label: l.strikeGuidelines, onTap: onGuidelines),
                        if (onAppeal != null) LinkRow(label: l.strikeAppeal, onTap: onAppeal),
                      ]
                    : const [],
              ),
              builder: (context, endPadding) => s is StrikeLoadFailed
                  ? Padding(
                      padding: EdgeInsets.only(bottom: endPadding),
                      child: FailureStateRegion(
                        child: FailureStateCard(
                          title: l.genericError,
                          failure: s.failure,
                          onRetry: onRetry,
                          retryLabel: l.strikeRetry,
                        ),
                      ),
                    )
                  : NavigationScrollView(
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(24, 77, 24, 24 + endPadding),
                      child: s is StrikeShown
                          ? _Notice(state: s, thumbnail: thumbnail)
                          : FailureStateCard(
                              title: l.genericError,
                              failure: s is StrikeLoadFailed ? s.failure : null,
                              onRetry: onRetry,
                              retryLabel: l.strikeRetry,
                            ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.state, required this.thumbnail});

  final StrikeShown state;
  final ImageProvider? thumbnail;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final strike = state.strike;
    final last = strike.level is FinalStrikeWarning;
    final tag = switch (strike.level) {
      StrikeWarning() => l.strikeTagWarning,
      NumberedStrike(:final number, :final limit) => l.strikeTagStrike(number, limit),
      FinalStrikeWarning() => l.strikeTagFinal,
    };
    final violation = switch (strike.violation) {
      StrikeViolation.inappropriateContent => l.strikeViolationInappropriateContent,
      StrikeViolation.harassment => l.strikeViolationHarassment,
      StrikeViolation.fraud => l.strikeViolationFraud,
      StrikeViolation.impersonation => l.strikeViolationImpersonation,
    };
    final consequence = switch (strike.consequence) {
      NoPenalty() => l.strikeConsequenceNone,
      LessInSearch(:final days) => l.strikeConsequenceSearch(days),
      LessVisible(:final days) => l.strikeConsequenceVisibility(days),
      SuspensionNext() => l.strikeConsequenceSuspension,
    };
    final image = thumbnail;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: image != null
              ? _FlaggedThumbnail(image: image, label: l.strikeThumbnailLabel)
              : IconHero(
                  glyph: LucideGlyph.shieldAlert,
                  color: last ? AppColors.error : AppColors.warning,
                  background: last ? AppColors.coralTint : AppColors.creamSurface,
                ),
        ),
        const SizedBox(height: 24),
        Center(
          child: StatusPill(label: tag, kind: last ? StatusPillKind.critical : StatusPillKind.warning, height: 28),
        ),
        const SizedBox(height: 16),
        _centered(FText(l.strikeTitle, style: AppText.h3, align: TextAlign.center)),
        const SizedBox(height: 16),
        KvCard(
          rowHeight: 30,
          rows: [
            KvRow(l.strikeViolationLabel, violation),
            KvRow(l.strikeCallLabel, DateFormat('d MMM y, h:mm a', locale).format(strike.callAt.toLocal())),
            KvRow(l.strikeExpiresLabel, DateFormat('d MMM y', locale).format(strike.expiresAt.toLocal())),
          ],
        ),
        const SizedBox(height: 16),
        _centered(
          FText(consequence, style: AppText.body, align: TextAlign.center),
          maxWidth: _consequenceWidth,
        ),
        if (state.ackFailed) ...[
          const SizedBox(height: 16),
          FailureStateCard(title: l.genericError, failure: state.failure, compact: true),
        ],
      ],
    );
  }

  /// The generator wraps the consequence at 320 px of its estimated glyph widths (`tw()`),
  /// which measures this copy 2 to 4% wider than the real glyphs; 310 px of real text breaks
  /// the lines where the frames do.
  static const double _consequenceWidth = 310;

  static Widget _centered(Widget text, {double maxWidth = 320}) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: text,
    ),
  );
}

/// The flagged content in place of the hero (`s57(thumb=True)`): a Cream Surface blob behind,
/// the image blurred (sigma 6, the frame's `stdDeviation`) in a 112 px square with radius 20,
/// Navy at 25% over it and a White `eye-off` 32 in the middle.
class _FlaggedThumbnail extends StatelessWidget {
  const _FlaggedThumbnail({required this.image, required this.label});

  final ImageProvider image;
  final String label;

  static const double _size = 112;
  static const _radius = BorderRadius.all(Radius.circular(20));

  /// SVG filters work in linear RGB (`color-interpolation-filters` defaults to `linearRGB`),
  /// so the blur runs between the two gamma conversions; in sRGB the light and dark parts of
  /// the image would mix visibly darker than in the frame.
  static final _blur = ui.ImageFilter.compose(
    outer: const ColorFilter.linearToSrgbGamma(),
    inner: ui.ImageFilter.compose(
      outer: ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6, tileMode: TileMode.decal),
      inner: const ColorFilter.srgbToLinearGamma(),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: label,
      child: SizedBox.square(
        dimension: _size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(left: -28, top: -2, child: SoftBlob(rx: 84, ry: 64, color: AppColors.creamSurface)),
            ClipRRect(
              borderRadius: _radius,
              child: ImageFiltered(
                imageFilter: _blur,
                child: Image(
                  image: image,
                  width: _size,
                  height: _size,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (context, error, stack) => const SizedBox.square(dimension: _size),
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(color: AppColors.navy.withValues(alpha: 0.25), borderRadius: _radius),
              child: const SizedBox.square(dimension: _size),
            ),
            const Positioned(
              left: 40,
              top: 40,
              child: LucideIcon(LucideGlyph.eyeOff, size: 32, color: AppColors.white),
            ),
          ],
        ),
      ),
    );
  }
}
