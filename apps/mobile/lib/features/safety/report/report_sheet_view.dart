import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:dilki_mobile/core/network/failure_message.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/safety/report/data/report_repository.dart';
import 'package:dilki_mobile/features/safety/report/report_controller.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/art/icon_hero.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/inline_message.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/selection/option_card.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

String reportReasonLabel(AppLocalizations l, ReportReason r) => switch (r) {
  ReportReason.nudity => l.reportReasonNudity,
  ReportReason.harassment => l.reportReasonHarassment,
  ReportReason.underage => l.reportReasonUnderage,
  ReportReason.fraud => l.reportReasonFraud,
  ReportReason.impersonation => l.reportReasonImpersonation,
};

/// `report_sheet()`: the 39 Report Sheet, laid out from the sheet top. The form sheet starts
/// 140 px below the top of the screen with the button on the bottom inset; Success is a
/// shorter sheet (420 px with the inset) with the hero, the case ID and Done.
class ReportSheetView extends StatelessWidget {
  const ReportSheetView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.commentController,
    required this.commentFocus,
    required this.onClose,
    required this.onReason,
    required this.onPickScreenshot,
    required this.onRemoveScreenshot,
    required this.onSubmit,
    required this.onRetryTarget,
    required this.onDone,
  });

  final ReportState state;
  final bool deviceOnline;
  final TextEditingController commentController;
  final FocusNode commentFocus;
  final VoidCallback onClose;
  final ValueChanged<ReportReason> onReason;
  final VoidCallback onPickScreenshot;
  final VoidCallback onRemoveScreenshot;
  final VoidCallback onSubmit;

  /// Null when there is nothing to load again (39 opened without a person).
  final VoidCallback? onRetryTarget;
  final VoidCallback onDone;

  static const formTop = 140.0;
  static const doneHeight = 420.0;

  @override
  Widget build(BuildContext context) {
    final inset = math.max(MediaQuery.paddingOf(context).bottom, 16.0);
    if (state.phase == ReportPhase.done) {
      return DilkiSheet(
        child: _Done(state: state, inset: inset, onDone: onDone),
      );
    }
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    final height = math.max(media.size.height - formTop - keyboard, 320.0);
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: height,
        child: DilkiSheet(
          child: _Form(view: this, inset: keyboard > 0 ? 16 : inset),
        ),
      ),
    );
  }
}

class _Form extends StatelessWidget {
  const _Form({required this.view, required this.inset});

  final ReportSheetView view;
  final double inset;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = view.state;
    final target = s.target;
    final busy = s.phase == ReportPhase.submitting;
    final banner = switch (target) {
      TargetFailed(:final failure) => FailureStateCard(
        title: l.reportTargetFailed,
        failure: failure,
        online: view.deviceOnline,
        onRetry: view.onRetryTarget,
        retryLabel: l.reportRetry,
        compact: true,
      ),
      _ when !view.deviceOnline => PersistentBanner(message: l.reportOffline, variant: BannerVariant.offline),
      _ when s.phase == ReportPhase.failed => FailureStateCard(
        title: l.reportSendFailed,
        failure: s.failure,
        online: view.deviceOnline,
        compact: true,
      ),
      _ => null,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        switch (target) {
          TargetLoaded(:final target) => SheetTopBar(
            title: l.reportTitle(target.name),
            onClose: view.onClose,
            closeLabel: l.reportClose,
          ),
          _ => Stack(
            children: [
              SheetTopBar(title: '', onClose: view.onClose, closeLabel: l.reportClose),
              Positioned(
                left: 24,
                top: 27,
                child: Semantics(label: l.reportLoading, child: const Skeleton(width: 160, height: 24)),
              ),
            ],
          ),
        },
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 4),
                FText(l.reportPrivacy, style: AppText.notice),
                const SizedBox(height: 15),
                if (banner != null) ...[banner, const SizedBox(height: 8)],
                for (final r in ReportReason.values)
                  _ReasonRow(
                    label: reportReasonLabel(l, r),
                    selected: s.reason == r,
                    onTap: busy ? null : () => view.onReason(r),
                  ),
                const SizedBox(height: 8),
                BaselineBox(
                  baseline: 15,
                  style: AppText.label,
                  child: FText(l.reportScreenshot, style: AppText.label),
                ),
                const SizedBox(height: 28 - 15 + 13.92 - 20),
                if (ReportController.evidenceAvailable) ...[
                  _ScreenshotTile(
                    shot: s.shot,
                    enabled: !busy,
                    onPick: view.onPickScreenshot,
                    onRemove: view.onRemoveScreenshot,
                  ),
                  if (s.shot case ShotFailed(:final rejected)) ...[
                    InlineMessage(message: rejected ? l.reportScreenshotRejected : l.reportScreenshotFailed),
                    const SizedBox(height: 12),
                  ],
                ] else ...[
                  // Evidence uploads are not served yet: the tile is shown greyed out, not tappable.
                  Align(
                    alignment: Alignment.centerLeft,
                    child: ExcludeSemantics(child: Opacity(opacity: 0.4, child: _ScreenshotTile.disabledTile())),
                  ),
                  const SizedBox(height: 8),
                  InlineMessage(
                    message: l.reportScreenshotUnavailable,
                    color: AppColors.slate,
                    glyph: LucideGlyph.info,
                  ),
                  const SizedBox(height: 12),
                ],
                _CommentField(
                  controller: view.commentController,
                  focusNode: view.commentFocus,
                  hint: l.reportCommentHint,
                  enabled: !busy,
                ),
                const SizedBox(height: 12),
                InlineMessage(message: l.reportAlsoBlocks, color: AppColors.slate, glyph: LucideGlyph.userX),
                const SizedBox(height: 16),
                DilkiButton(
                  label: l.reportSubmit,
                  kind: DilkiButtonKind.destructive,
                  loading: busy,
                  onPressed:
                      s.canSubmit &&
                          view.deviceOnline &&
                          (s.failure == null ||
                              FailureMessage.resolve(l, failure: s.failure, title: l.reportSendFailed).retryable)
                      ? view.onSubmit
                      : null,
                ),
                SizedBox(height: inset),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A 44 px reason row: the radio centred 18 px in, the label 42 px in on the baseline 27.
class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  static const _style = FStyle(size: 15, weight: FontWeight.w400, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    final style = selected ? _style.copyWith(weight: FontWeight.w500) : _style;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 6, top: 10),
                child: DilkiRadio(selected: selected),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: BaselineBox(
                    baseline: 27,
                    style: style,
                    child: FText(label, style: style, color: AppColors.navy),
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

/// The 64 px screenshot tile: dashed White with the image-plus icon; Skeleton with a spinner and
/// a progress bar 6 px under it while uploading; the picture with a remove button once added.
class _ScreenshotTile extends StatelessWidget {
  const _ScreenshotTile({required this.shot, required this.enabled, required this.onPick, required this.onRemove});

  final ReportShot shot;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  static const size = 64.0;

  /// The dashed add tile without a tap target, for when evidence cannot be attached.
  static Widget disabledTile() => const CustomPaint(
    painter: _DashedTilePainter(),
    child: SizedBox.square(
      dimension: size,
      child: Center(child: LucideIcon(LucideGlyph.imagePlus, color: AppColors.slate)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final Widget tile = switch (shot) {
      ShotUploading(:final fraction) => Semantics(
        label: l.reportScreenshotUploading,
        value: '${(fraction.clamp(0.0, 1.0) * 100).round()}%',
        excludeSemantics: true,
        child: SizedBox(
          width: size,
          height: size + 16,
          child: Stack(
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(color: AppColors.skeleton, borderRadius: BorderRadius.circular(12)),
                alignment: Alignment.center,
                child: const DilkiSpinner(color: AppColors.blue, radius: 10),
              ),
              Positioned(
                left: 0,
                top: 70,
                child: Container(
                  width: size,
                  height: 4,
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                  child: FractionallySizedBox(
                    widthFactor: fraction.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ShotReady(:final bytes) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  bytes,
                  width: size,
                  height: size,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  // A 64 px tile: no need to decode the whole screenshot.
                  cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                ),
              ),
              _removeButton(l),
            ],
          ),
        ),
      ),
      // A failed one keeps the add tile (pick another) and can be removed, as its message says.
      ShotFailed() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: SizedBox.square(
          dimension: size,
          child: Stack(clipBehavior: Clip.none, children: [_addTile(l), _removeButton(l)]),
        ),
      ),
      ShotNone() => Padding(padding: const EdgeInsets.only(bottom: 16), child: _addTile(l)),
    };
    return Align(alignment: Alignment.centerLeft, child: tile);
  }

  Widget _addTile(AppLocalizations l) => Semantics(
    button: true,
    label: l.reportAddScreenshot,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: enabled ? onPick : null,
      child: const CustomPaint(
        painter: _DashedTilePainter(),
        child: SizedBox.square(
          dimension: size,
          child: Center(child: LucideIcon(LucideGlyph.imagePlus, color: AppColors.blue)),
        ),
      ),
    ),
  );

  Widget _removeButton(AppLocalizations l) => Positioned(
    right: -14,
    top: -14,
    child: Semantics(
      button: true,
      label: l.reportRemoveScreenshot,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onRemove : null,
        child: SizedBox.square(
          dimension: 44,
          child: Center(
            child: Container(
              width: 24,
              height: 24,
              decoration: const BoxDecoration(color: AppColors.navy, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: const LucideIcon(LucideGlyph.x, size: 14, color: AppColors.white),
            ),
          ),
        ),
      ),
    ),
  );
}

/// White, radius 12, a 1 px Border stroke dashed 4 on 4 (centred on the 0.5 px inset edge).
class _DashedTilePainter extends CustomPainter {
  const _DashedTilePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0.5, 0.5, size.width - 1, size.height - 1),
      const Radius.circular(12),
    );
    canvas.drawRRect(rrect, Paint()..color = AppColors.white);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.border;
    final path = Path()..addRRect(rrect);
    for (final PathMetric metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 4, metric.length)), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedTilePainter old) => false;
}

/// The 72 px multiline comment box (radius 20): the text or the hint 16 px in, first line top 14.
class _CommentField extends StatelessWidget {
  const _CommentField({required this.controller, required this.focusNode, required this.hint, required this.enabled});

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final bool enabled;

  static const _text = FStyle(size: 16, weight: FontWeight.w500, lineHeight: 24);
  static const _hint = FStyle(size: 16, weight: FontWeight.w400, lineHeight: 24, color: AppColors.placeholder);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final empty = controller.text.isEmpty;
      return SizedBox(
        height: 72,
        child: Glass(
          radius: 20,
          shadow: empty,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Stack(
              children: [
                if (empty) ExcludeSemantics(child: FText(hint, style: _hint)),
                Semantics(
                  label: hint,
                  textField: true,
                  child: EditableText(
                    contextMenuBuilder: buildSelectionToolbar,
                    controller: controller,
                    focusNode: focusNode,
                    readOnly: !enabled,
                    style: _text.textStyle(color: AppColors.navy),
                    strutStyle: StrutStyle.disabled,
                    cursorColor: AppColors.blue,
                    backgroundCursorColor: AppColors.border,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    inputFormatters: [LengthLimitingTextInputFormatter(ReportRepository.commentMax)],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Success: the 96 px success hero centred 92 px under the sheet top, H3 title at 164, Body
/// 8 px lower (300 px wide), the case ID 24 px under the body and Done on the bottom inset.
class _Done extends StatelessWidget {
  const _Done({required this.state, required this.inset, required this.onDone});

  final ReportState state;
  final double inset;
  final VoidCallback onDone;

  static const _caseStyle = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 19, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final name = switch (state.target) {
      TargetLoaded(:final target) => target.name,
      _ => null,
    };
    final caseId = state.caseId;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: ReportSheetView.doneHeight - 34 + inset),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(bottom: 56 + inset + 24),
            child: Semantics(
              liveRegion: true,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 44),
                  const Center(
                    child: IconHero(
                      glyph: LucideGlyph.checkCircle,
                      color: AppColors.success,
                      diameter: 96,
                      iconSize: 48,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Semantics(
                      header: true,
                      child: FText(l.reportDoneTitle, style: AppText.h3, align: TextAlign.center),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: SizedBox(
                      width: 300,
                      child: FText(
                        name == null ? l.reportDoneBodyNoName : l.reportDoneBody(name),
                        style: AppText.body,
                        align: TextAlign.center,
                      ),
                    ),
                  ),
                  if (caseId != null)
                    BaselineBox(
                      baseline: 24,
                      style: _caseStyle,
                      child: FText(l.reportCaseId(caseId), style: _caseStyle, align: TextAlign.center),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: inset,
            child: DilkiButton(label: l.reportDone, onPressed: onDone),
          ),
        ],
      ),
    );
  }
}
