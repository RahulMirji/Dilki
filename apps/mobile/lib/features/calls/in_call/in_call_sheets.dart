import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';

/// The 19 shield sheet (`overflow_sheet()`): "Stay safe", then Report or block (39) and Safety
/// tips (59), 56 px rows with a 24 px icon at x 24 and the label at x 60.
class SafetySheet extends StatelessWidget {
  const SafetySheet({super.key, required this.onReport, required this.onTips});

  final VoidCallback onReport;
  final VoidCallback onTips;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    Widget row(LucideGlyph glyph, String label, VoidCallback onTap) => Semantics(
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
              Positioned(left: 24, top: 16, child: LucideIcon(glyph, color: AppColors.navy)),
              Positioned(
                left: 60,
                right: 24,
                top: 0,
                child: BaselineBox(
                  baseline: 33,
                  style: AppText.bodyMedium,
                  child: FText(label, style: AppText.bodyMedium),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(top: 24, bottom: 24 + (bottom == 0 ? 34 : bottom)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: SizedBox(
                height: 38,
                child: Semantics(header: true, child: FText(l.inCallStaySafe, style: AppText.h3)),
              ),
            ),
            row(LucideGlyph.flag, l.inCallReportBlock, onReport),
            row(LucideGlyph.shieldCheck, l.inCallSafetyTips, onTips),
          ],
        ),
      ),
    );
  }
}

/// One text message of the in-call chat drawer.
@immutable
class InCallMessage {
  const InCallMessage({required this.text, required this.mine});

  final String text;
  final bool mine;
}

/// A responsive in-call conversation sheet. Unavailable chat cannot compose or
/// show local-only messages as though they were delivered to the other participant.
class InCallChatDrawer extends StatelessWidget {
  const InCallChatDrawer({
    super.key,
    required this.name,
    required this.messages,
    required this.controller,
    required this.onSend,
    required this.onClose,
    this.focusNode,
    this.available = true,
  });

  final String name;
  final List<InCallMessage> messages;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onSend;
  final VoidCallback onClose;
  final bool available;

  static double heightOf(BuildContext context) => MediaQuery.sizeOf(context).height * 0.58;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final bottom = keyboard > 0 ? 0.0 : MediaQuery.paddingOf(context).bottom;
    final usable = (screen.height - keyboard - MediaQuery.viewPaddingOf(context).top - 12).clamp(0.0, double.infinity);
    final sheetHeight = heightOf(context).clamp(0.0, usable);
    final compact = sheetHeight < 360;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: sheetHeight,
        child: _CallSheetSurface(
          child: Column(
            children: [
              _SheetHandle(compact: compact),
              Padding(
                padding: EdgeInsets.fromLTRB(24, compact ? 4 : 8, 12, compact ? 4 : 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: FText(
                          l.inCallChatWith(name),
                          style: compact ? AppText.bodyMedium : AppText.h4,
                          color: AppColors.navy,
                          maxLines: compact ? 1 : 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TopBarButton(
                      glyph: LucideGlyph.x,
                      onTap: onClose,
                      semanticLabel: l.inCallClose,
                      look: TopBarButtonLook.bare,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: available
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                        physics: const ClampingScrollPhysics(),
                        children: [
                          for (final m in messages) ...[_Bubble(message: m), const SizedBox(height: 10)],
                        ],
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 12),
                            Container(
                              width: 64,
                              height: 64,
                              decoration: const BoxDecoration(color: AppColors.blueTint, shape: BoxShape.circle),
                              child: const Center(
                                child: LucideIcon(LucideGlyph.messageCircle, color: AppColors.blue, size: 28),
                              ),
                            ),
                            const SizedBox(height: 16),
                            FText(l.callChatSoon, style: AppText.body, color: AppColors.slate, align: TextAlign.center),
                          ],
                        ),
                      ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottom),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: available,
                        readOnly: !available,
                        minLines: 1,
                        maxLines: compact ? 1 : 3,
                        style: AppText.body.textStyle(color: available ? AppColors.navy : AppColors.disabledText),
                        cursorColor: AppColors.blue,
                        textInputAction: TextInputAction.send,
                        onSubmitted: available
                            ? (value) {
                                final text = value.trim();
                                if (text.isNotEmpty) onSend(text);
                              }
                            : null,
                        decoration: InputDecoration(
                          hintText: l.inCallTypeMessage,
                          hintStyle: AppText.body.textStyle(
                            color: available ? AppColors.placeholder : AppColors.disabledText,
                          ),
                          filled: true,
                          fillColor: AppColors.creamSurface,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          disabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: const BorderSide(color: AppColors.border),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(28),
                            borderSide: const BorderSide(color: AppColors.blue, width: 2),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) {
                        final text = controller.text.trim();
                        final canSend = available && text.isNotEmpty;
                        return Semantics(
                          button: true,
                          enabled: canSend,
                          label: l.inCallSend,
                          excludeSemantics: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: canSend ? () => onSend(text) : null,
                            child: Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: canSend ? AppColors.blue : AppColors.disabledButton,
                                shape: BoxShape.circle,
                              ),
                              child: const Center(child: LucideIcon(LucideGlyph.send, color: AppColors.white)),
                            ),
                          ),
                        );
                      },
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

/// Reaction choices remain visibly unavailable until peer delivery is implemented.
/// Merely opening this sheet never sends or locally simulates a received reaction.
class CallReactionsSheet extends StatelessWidget {
  const CallReactionsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final reactions = [
      (l.callReactionLove, l.callReactionLoveLabel),
      (l.callReactionSmile, l.callReactionSmileLabel),
      (l.callReactionLaugh, l.callReactionLaughLabel),
      (l.callReactionClap, l.callReactionClapLabel),
      (l.callReactionWave, l.callReactionWaveLabel),
      (l.callReactionCelebrate, l.callReactionCelebrateLabel),
    ];
    final bottom = MediaQuery.paddingOf(context).bottom;
    return _CallSheetSurface(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SheetHandle(),
            const SizedBox(height: 12),
            Semantics(
              header: true,
              child: FText(l.callControlEmojis, style: AppText.h4, color: AppColors.navy),
            ),
            const SizedBox(height: 8),
            FText(l.callReactionsSoon, style: AppText.body, color: AppColors.slate),
            const SizedBox(height: 24),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth < 260 || MediaQuery.textScalerOf(context).scale(14) > 21 ? 2 : 3;
                final itemWidth = (constraints.maxWidth - (columns - 1) * 12) / columns;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final reaction in reactions)
                      Semantics(
                        button: true,
                        enabled: false,
                        label: reaction.$2,
                        excludeSemantics: true,
                        child: Container(
                          width: itemWidth,
                          constraints: const BoxConstraints(minHeight: 88),
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppColors.creamSurface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Column(
                            children: [
                              Text(
                                reaction.$1,
                                style: const TextStyle(fontSize: 30, height: 1.2),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 8),
                              FText(
                                reaction.$2,
                                style: AppText.caption,
                                color: AppColors.tertiary,
                                align: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CallSheetSurface extends StatelessWidget {
  const _CallSheetSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
    child: ColoredBox(color: AppColors.white.withValues(alpha: 0.98), child: child),
  );
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle({this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 4,
      margin: EdgeInsets.symmetric(vertical: compact ? 8 : 12),
      decoration: BoxDecoration(color: AppColors.disabledButton, borderRadius: BorderRadius.circular(2)),
    ),
  );
}

/// `bubble()`: sent Blue with White text on the right, received White with a Card Border on the
/// left, radius 18, up to 256 wide, text 16 px in and 10 px down.
class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final InCallMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.mine;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 256),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          decoration: BoxDecoration(
            color: mine ? AppColors.blue : AppColors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          foregroundDecoration: mine
              ? null
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.cardBorder, strokeAlign: BorderSide.strokeAlignCenter),
                ),
          child: FText(message.text, style: AppText.body, color: mine ? AppColors.white : AppColors.navy, maxLines: 6),
        ),
      ),
    );
  }
}
