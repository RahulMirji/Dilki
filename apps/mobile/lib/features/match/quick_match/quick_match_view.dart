import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/match/data/match_repository.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// 13.1 Quick Match Picker (`qm_sheet()`): title, the Voice and Video cards, the balance line,
/// "Match my languages first" and Start Matching after real call availability loads.
class QuickMatchSheetView extends StatelessWidget {
  const QuickMatchSheetView({
    super.key,
    required this.selected,
    required this.loading,
    this.failure,
    required this.onRetry,
    required this.offline,
    required this.matchLanguages,
    required this.onSelect,
    required this.onMatchLanguages,
    required this.onStart,
    this.voiceRate,
    this.videoRate,
  });

  final MatchMode? selected;

  /// Null while the prices load.
  final bool loading;
  final AppFailure? failure;
  final VoidCallback onRetry;
  final bool offline;
  final bool matchLanguages;
  final ValueChanged<MatchMode> onSelect;
  final ValueChanged<bool> onMatchLanguages;
  final VoidCallback onStart;
  final int? voiceRate, videoRate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final sel = selected;
    final start = !offline && !loading && failure == null ? onStart : null;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(24, 24, 24, 34 + MediaQuery.paddingOf(context).bottom - 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FText(l.qmTitle, style: AppText.h3, color: AppColors.navy),
            const SizedBox(height: 16),
            if (offline) ...[
              PersistentBanner(message: l.offlineBanner, variant: BannerVariant.offline),
              const SizedBox(height: 16),
            ],
            Row(
              children: [
                for (final m in MatchMode.values) ...[
                  if (m == MatchMode.video) const SizedBox(width: 12),
                  // The two cards share the row (165 each at 390, as in the frame).
                  Expanded(
                    child: _ModeCard(
                      mode: m,
                      label: m == MatchMode.voice ? l.qmVoice : l.qmVideo,
                      selected: sel == m,
                      onTap: () => onSelect(m),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            if (voiceRate != null && videoRate != null)
              Row(
                children: [
                  const LucideIcon(LucideGlyph.gem, size: 16, color: AppColors.blue),
                  const SizedBox(width: 6),
                  FText(
                    l.hostsRatePerMin((sel == MatchMode.video ? videoRate : voiceRate)!),
                    style: AppText.notice,
                    color: AppColors.slate,
                  ),
                ],
              )
            else
              FText(l.callNonBillable, style: AppText.notice, color: AppColors.slate),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FText(l.qmMatchLanguages, style: AppText.bodyMedium, color: AppColors.navy),
                ),
                const SizedBox(width: 12),
                DilkiSwitch(
                  on: matchLanguages,
                  label: l.qmMatchLanguages,
                  onChanged: loading ? null : onMatchLanguages,
                ),
              ],
            ),
            const SizedBox(height: 24),
            FText(
              matchLanguages ? l.qmLanguagePreferenceBody : l.qmAnyLanguageBody,
              style: AppText.notice,
              color: AppColors.slate,
            ),
            const SizedBox(height: 16),
            if (failure case final error?)
              FailureStateCard(
                title: l.qmSetupFailedTitle,
                failure:
                    error is ApiFailure && ['CALL_ALREADY_IN_CALL', 'CALL_FEATURE_UNAVAILABLE'].contains(error.code)
                    ? null
                    : error,
                fallbackBody: error is ApiFailure && error.code == 'CALL_ALREADY_IN_CALL'
                    ? l.qmAlreadyInCall
                    : error is ApiFailure && error.code == 'CALL_FEATURE_UNAVAILABLE'
                    ? l.qmUnavailable
                    : null,
                online: !offline,
                onRetry: onRetry,
                compact: true,
              )
            else
              DilkiButton(label: l.qmStart, onPressed: start, loading: loading),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode, required this.label, required this.selected, required this.onTap});

  final MatchMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final content = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 16,
          top: 16,
          child: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: selected ? AppColors.white : AppColors.blueTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: LucideIcon(mode == MatchMode.voice ? LucideGlyph.phone : LucideGlyph.video, color: AppColors.blue),
            ),
          ),
        ),
        if (selected)
          const Positioned(
            right: 16,
            top: 16,
            child: SizedBox.square(
              dimension: 24,
              child: DecoratedBox(
                decoration: BoxDecoration(color: AppColors.blue, shape: BoxShape.circle),
                child: Center(child: LucideIcon(LucideGlyph.check, size: 14, color: AppColors.white)),
              ),
            ),
          ),
        Positioned(
          left: 16,
          top: 0,
          child: BaselineBox(
            baseline: 95,
            style: AppText.h4,
            child: FText(label, style: AppText.h4, color: AppColors.navy, maxLines: 1),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 108,
          child: CustomPaint(
            painter: selected ? const _SelectedPainter() : const GlassPainter(radius: 20),
            child: content,
          ),
        ),
      ),
    );
  }
}

class _SelectedPainter extends CustomPainter {
  const _SelectedPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2), 16);
    canvas.drawRRect(rr, Paint()..color = AppColors.blueTint);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.blue,
    );
  }

  @override
  bool shouldRepaint(_SelectedPainter old) => false;
}

/// Switch (`switch()` of the generator): 52 x 32 track (Blue on, Disabled Button off), 26 px
/// White knob with `sh-sm`, in a 48 px tall touch area.
class DilkiSwitch extends StatelessWidget {
  const DilkiSwitch({super.key, required this.on, required this.label, required this.onChanged});

  final bool on;
  final String label;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cb = onChanged;
    return Semantics(
      toggled: on,
      label: label,
      enabled: cb != null,
      onTap: cb == null ? null : () => cb(!on),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: cb == null ? null : () => cb(!on),
        child: SizedBox(width: 52, height: 32, child: CustomPaint(painter: _SwitchPainter(on))),
      ),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  const _SwitchPainter(this.on);
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(svgRRect(Offset.zero & size, 16), Paint()..color = on ? AppColors.blue : AppColors.disabledButton);
    final kx = on ? size.width - 3 - 13 : 3 + 13.0;
    final knob = RRect.fromRectAndRadius(
      Rect.fromCircle(center: Offset(kx, 16), radius: 13),
      const Radius.circular(13),
    );
    paintSvgShadow(canvas, knob, AppShadows.small);
    canvas.drawRRect(knob, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_SwitchPainter old) => old.on != on;
}
