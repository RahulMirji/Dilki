import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/caret.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// Cover photo states (`cover()` in `_gen/screens_d.py`).
enum HostCoverLook { empty, photo, uploading, review, rejected }

/// The bottom Save button: hidden, filled, or filled with the spinner.
enum HostSaveLook { hidden, primary, loading }

/// The banner above the content, when there is one.
enum HostBannerLook { none, offline, error }

/// 26 Host Profile (`s26_body()` in the design generator), drawn from one state. The
/// content scrolls from the tab title (y 103) to the screen's bottom edge, behind the host bar
/// and the Save button above it. The screen puts it in the app shell, which draws the host bar.
class HostProfileView extends StatelessWidget {
  const HostProfileView({
    super.key,
    required this.cover,
    required this.coverImage,
    required this.coverProgress,
    required this.greeting,
    required this.greetingController,
    required this.greetingFocusNode,
    required this.greetingFocused,
    required this.atLimit,
    required this.languages,
    required this.save,
    required this.banner,
    required this.toast,
    required this.unsavedDialog,
    this.scrollController,
    required this.onCover,
    required this.onGreetingChanged,
    required this.onEditLanguages,
    required this.onAccount,
    required this.onSwitchUser,
    required this.onSave,
    this.onDialogSave,
    this.onDialogDiscard,
    this.onLogOut,
  });

  final HostCoverLook cover;
  final ImageProvider? coverImage;

  /// Upload progress of the cover, 0 to 100.
  final int coverProgress;
  final String greeting;
  final TextEditingController greetingController;
  final FocusNode greetingFocusNode;
  final bool greetingFocused;
  final bool atLimit;
  final List<String> languages;
  final HostSaveLook save;
  final HostBannerLook banner;
  final bool toast;

  /// Draws the unsaved-changes dialog over the screen (the screen shows the real one as a route).
  final bool unsavedDialog;
  final ScrollController? scrollController;
  final VoidCallback onCover;
  final ValueChanged<String> onGreetingChanged;
  final VoidCallback onEditLanguages;
  final VoidCallback onAccount;
  final VoidCallback onSwitchUser;
  final VoidCallback onSave;
  final VoidCallback? onDialogSave;
  final VoidCallback? onDialogDiscard;
  final VoidCallback? onLogOut;

  static const contentTop = 103.0;

  /// The offline and save-error banners are two lines (62 px) in the frames.
  static const _bannerHeight = 62.0;

  static const greetingMax = 120;

  /// The frames' `BAR_TOP` (746 of 844) above the screen's bottom edge: 4 px above the floating
  /// host bar. The Save button and the toast end 16 px above it.
  static double _barTop(BuildContext context) =>
      DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom) + 4;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    // The content runs on behind the bar and Save to the bottom edge; its end scrolls clear of
    // them, to 24 px above the bar (or above Save).
    final endRoom = _barTop(context) + 24;
    final banner = switch (this.banner) {
      HostBannerLook.none => null,
      HostBannerLook.offline => PersistentBanner(message: l.storeOffline, variant: BannerVariant.offline),
      HostBannerLook.error => PersistentBanner(message: l.hostProfileSaveError, variant: BannerVariant.error),
    };
    return DilkiBackground(
      child: Stack(
        children: [
          // The content keeps its place (from y 119); a banner at y 107 covers its top, and the
          // content is clipped 4 px under the banner (`s26_body(top_banner=...)`).
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: 0,
            child: _ClipBelow(
              top: banner == null ? 0 : _bannerHeight + 8,
              child: SingleChildScrollView(
                controller: scrollController,
                physics: const ClampingScrollPhysics(),
                // The end has room to scroll 140 px past the last card above the bar (View-Scrolled
                // scrolls the content 114 px).
                padding: EdgeInsets.fromLTRB(24, 16, 24, 140 + endRoom),
                child: _content(l),
              ),
            ),
          ),
          if (banner != null) Positioned(left: 24, right: 24, top: contentTop + 4, child: banner),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: DilkiTopBar(largeTitle: l.hostProfileTitle),
          ),
        ],
      ),
    );
  }

  /// The toast and the unsaved-changes dialog, which the frames draw over the host bar: the screen
  /// passes this to the shell's overlay.
  Widget? overlay(BuildContext context) {
    if (!toast && !unsavedDialog) return null;
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (toast)
          Positioned(
            left: 24,
            right: 24,
            // `toast(BAR_TOP - 16 - 48)`: its bottom 16 px above the frame's bar top.
            bottom: _barTop(context) + 16,
            child: Semantics(liveRegion: true, child: DilkiToast(message: l.hostProfileSaved)),
          ),
        if (unsavedDialog) ...[
          Positioned.fill(child: ColoredBox(color: AppColors.scrim)),
          Center(
            child: DilkiDialog(
              title: l.hostProfileUnsavedTitle,
              body: l.hostProfileUnsavedBody,
              actions: [
                DilkiButton(label: l.hostProfileSave, onPressed: onDialogSave ?? onSave),
                DilkiButton(label: l.hostProfileDiscard, kind: DilkiButtonKind.ghost, onPressed: onDialogDiscard),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _content(AppLocalizations l) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Cover(look: cover, image: coverImage, progress: coverProgress, onTap: onCover),
      const SizedBox(height: 24),
      _Label(l.hostProfileGreeting),
      const SizedBox(height: 8),
      _GreetingBox(
        controller: greetingController,
        focusNode: greetingFocusNode,
        focused: greetingFocused,
        hint: l.hostProfileGreetingHint,
        onChanged: onGreetingChanged,
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 19,
        child: Stack(
          children: [
            if (atLimit) _LimitLine(text: l.hostProfileLimit),
            Positioned(
              right: 0,
              top: 0,
              child: BaselineBox(
                baseline: 14,
                style: AppText.notice,
                child: FText(
                  '${greeting.characters.length}/$greetingMax',
                  style: AppText.notice,
                  color: atLimit ? AppColors.error : null,
                ),
              ),
            ),
          ],
        ),
      ),
      if (save != HostSaveLook.hidden) ...[
        const SizedBox(height: 16),
        DilkiButton(label: l.hostProfileSave, loading: save == HostSaveLook.loading, onPressed: onSave),
      ],
      const SizedBox(height: 24),
      SizedBox(
        height: 20,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _Label(l.hostProfileLanguages)),
            Semantics(
              button: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onEditLanguages,
                child: BaselineBox(
                  baseline: 15,
                  style: AppText.label,
                  child: FText(l.hostProfileEdit, style: AppText.label, color: AppColors.blue),
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [for (final lang in languages) _ReadonlyChip(lang)]),
      const SizedBox(height: 24),
      SizedBox(
        height: 112,
        child: Glass(
          radius: 20,
          child: Column(
            children: [
              _MenuRow(label: l.hostProfileAccountSettings, glyph: LucideGlyph.settings, onTap: onAccount),
              _MenuRow(
                label: l.hostProfileSwitchUser,
                glyph: LucideGlyph.arrowLeftRight,
                onTap: onSwitchUser,
                last: true,
              ),
            ],
          ),
        ),
      ),
      if (onLogOut != null) ...[
        const SizedBox(height: 16),
        DilkiButton(label: l.settingsLogOut, kind: DilkiButtonKind.destructive, onPressed: onLogOut),
      ],
    ],
  );
}

/// Clips [child] to the area below [top] (the content under a banner).
class _ClipBelow extends StatelessWidget {
  const _ClipBelow({required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(clipper: _BelowClipper(top), child: child);
}

class _BelowClipper extends CustomClipper<Rect> {
  const _BelowClipper(this.top);

  final double top;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, top, size.width, size.height);

  @override
  bool shouldReclip(_BelowClipper old) => old.top != top;
}

/// The red "That's the limit" line under the greeting (13/500 Error on the baseline 14).
class _LimitLine extends StatelessWidget {
  const _LimitLine({required this.text});

  final String text;

  static const _style = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.error);

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: BaselineBox(
      baseline: 14,
      style: _style,
      child: FText(text, style: _style),
    ),
  );
}

/// A 14/600 Navy section label on the baseline 15 of a 20 px line.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 20,
    child: Semantics(
      header: true,
      child: BaselineBox(
        baseline: 15,
        style: AppText.label,
        child: FText(text, style: AppText.label),
      ),
    ),
  );
}

/// `cover()`: 342 x 192 at radius 16. Empty: Blue Tint with the camera and "Add cover photo".
/// Otherwise the photo, with the uploading bar, the Under review pill or the rejected notice, and
/// the White "Change" chip.
class _Cover extends StatelessWidget {
  const _Cover({required this.look, required this.image, required this.progress, required this.onTap});

  final HostCoverLook look;
  final ImageProvider? image;
  final int progress;
  final VoidCallback onTap;

  static const _add = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20, color: AppColors.blue);
  static const _white14 = FStyle(size: 14, weight: FontWeight.w600, lineHeight: 20, color: AppColors.white);
  static const _white13 = FStyle(size: 13, weight: FontWeight.w400, lineHeight: 19, color: AppColors.white);
  static const _chip = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final image = this.image;
    Widget centred(String text, FStyle style, double baseline) => Positioned(
      left: 0,
      right: 0,
      top: 0,
      child: BaselineBox(
        baseline: baseline,
        style: style,
        child: FText(text, style: style, align: TextAlign.center),
      ),
    );
    final Widget body;
    if (look == HostCoverLook.empty || image == null) {
      body = ColoredBox(
        color: AppColors.blueTint,
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 70,
              child: Center(child: LucideIcon(LucideGlyph.camera, color: AppColors.blue)),
            ),
            centred(l.hostProfileAddCover, _add, 120),
          ],
        ),
      );
    } else {
      body = Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: AppColors.coralTint),
          Image(image: image, fit: BoxFit.cover, excludeFromSemantics: true, gaplessPlayback: true),
          if (look == HostCoverLook.uploading) ...[
            ColoredBox(color: AppColors.navy.withValues(alpha: 0.4)),
            Positioned(
              left: 40,
              right: 40,
              top: 92,
              height: 8,
              child: _ProgressBar(
                fraction: progress / 100,
                track: AppColors.white.withValues(alpha: 0.4),
                fill: AppColors.white,
              ),
            ),
            centred(l.hostProfileUploading(progress), _white14, 124),
          ],
          if (look == HostCoverLook.rejected) ...[
            ColoredBox(color: AppColors.navy.withValues(alpha: 0.55)),
            const Positioned(
              left: 0,
              right: 0,
              top: 60,
              child: Center(child: LucideIcon(LucideGlyph.alertCircle, color: AppColors.white)),
            ),
            centred(l.hostProfileCoverRejected, _white14, 112),
            centred(l.hostProfileCoverRejectedHint, _white13, 132),
          ],
          if (look == HostCoverLook.review) Positioned(left: 12, top: 12, child: _ReviewPill(l.hostProfileUnderReview)),
          if (look != HostCoverLook.uploading)
            Positioned(
              right: 12,
              top: 148,
              child: Container(
                height: 32,
                padding: const EdgeInsets.only(left: 12, right: 10),
                decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LucideIcon(LucideGlyph.camera, size: 16, color: AppColors.navy),
                    ),
                    const SizedBox(width: 6),
                    BaselineBox(
                      baseline: 21,
                      style: _chip,
                      child: FText(l.hostProfileChange, style: _chip),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    }
    return Semantics(
      button: true,
      label: look == HostCoverLook.empty ? l.hostProfileAddCover : l.hostProfileChange,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: look == HostCoverLook.uploading ? null : onTap,
        child: SizedBox(
          height: 192,
          child: ClipRRect(borderRadius: BorderRadius.circular(16), child: body),
        ),
      ),
    );
  }
}

/// `status_pill()` of 26: White, a 1.5 px Warning outline, the clock and the label (28 high).
class _ReviewPill extends StatelessWidget {
  const _ReviewPill(this.label);

  final String label;

  static const _style = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 16);

  @override
  Widget build(BuildContext context) => Container(
    height: 28,
    padding: const EdgeInsets.only(left: 10, right: 12),
    decoration: BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: AppColors.warning, width: 1.5, strokeAlign: BorderSide.strokeAlignCenter),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: LucideIcon(LucideGlyph.clock, size: 16, color: AppColors.warning),
        ),
        const SizedBox(width: 6),
        BaselineBox(
          baseline: 18,
          style: _style,
          child: FText(label, style: _style),
        ),
      ],
    ),
  );
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.fraction, required this.track, required this.fill});

  final double fraction;
  final Color track;
  final Color fill;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final f = fraction.clamp(0.0, 1.0);
      return Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: track, borderRadius: BorderRadius.circular(c.maxHeight / 2)),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: c.maxWidth * f,
            child: DecoratedBox(
              decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(c.maxHeight / 2)),
            ),
          ),
        ],
      );
    },
  );
}

/// The multiline greeting input (`input_box(..., multiline=True)`): frosted, radius 20, at least 96
/// high, text 16/500 on 24 px lines from 14 px in; a 2 px Blue rim while focused.
class _GreetingBox extends StatelessWidget {
  const _GreetingBox({
    required this.controller,
    required this.focusNode,
    required this.focused,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool focused;
  final String hint;
  final ValueChanged<String> onChanged;

  static const _text = FStyle(size: 16, weight: FontWeight.w500, lineHeight: 24);
  static const _hint = FStyle(size: 16, weight: FontWeight.w400, lineHeight: 24, color: AppColors.placeholder);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final empty = controller.text.isEmpty;
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 96),
        child: CustomPaint(
          painter: GlassPainter(radius: 20, shadow: empty && !focused),
          foregroundPainter: focused ? const _FocusRimPainter() : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Stack(
              children: [
                if (empty) ExcludeSemantics(child: FText(hint, style: _hint)),
                // `input_box(multiline=True, state='focused')`: a 2 x 22 Blue caret at the text start,
                // 2 px below the first line's top (the field's own cursor is hidden).
                if (focused) const Positioned(left: 0, top: 2, child: IgnorePointer(child: BlinkingCaret())),
                Semantics(
                  textField: true,
                  label: hint,
                  child: EditableText(
                    contextMenuBuilder: buildSelectionToolbar,
                    controller: controller,
                    focusNode: focusNode,
                    style: _text.textStyle(color: AppColors.navy),
                    // Line boxes of 24 px with the text where FText puts it (frame baseline 23.5).
                    strutStyle: _text.strut,
                    cursorColor: AppColors.blue,
                    backgroundCursorColor: AppColors.border,
                    showCursor: false,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: onChanged,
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

class _FocusRimPainter extends CustomPainter {
  const _FocusRimPainter();

  @override
  void paint(Canvas canvas, Size size) => canvas.drawRRect(
    svgRRect(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2), 20),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.blue,
  );

  @override
  bool shouldRepaint(_FocusRimPainter old) => false;
}

/// `chip(state='readonly')`: Blue Tint, 40 high, the label 14/600 Navy, 16 px each side.
class _ReadonlyChip extends StatelessWidget {
  const _ReadonlyChip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 40,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(20)),
    child: BaselineBox(
      baseline: 25,
      style: AppText.label,
      child: FText(label, style: AppText.label),
    ),
  );
}

/// `menu_row()`: 56 high, the 24 px icon at 16, the 15/500 label at 52, the chevron, a 1 px divider.
class _MenuRow extends StatelessWidget {
  const _MenuRow({required this.label, required this.glyph, required this.onTap, this.last = false});

  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final bool last;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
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
              const Positioned(
                left: 52,
                right: 16,
                bottom: 0,
                height: 1,
                child: ColoredBox(color: AppColors.cardBorder),
              ),
          ],
        ),
      ),
    ),
  );
}
