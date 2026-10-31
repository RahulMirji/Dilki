import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/core/theme/app_text.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:frndu_mobile/shared/widgets/inputs/frndu_input.dart';
import 'package:frndu_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';
import 'package:frndu_mobile/shared/widgets/text/ftext.dart';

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
    return FrnduSheet(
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

/// The 19 chat drawer (`chat_drawer()`): a sheet from y 422 with "Chat with Priya", the close
/// button, the messages and the composer (input 278 wide, the send disc at x 342).
class InCallChatDrawer extends StatelessWidget {
  const InCallChatDrawer({
    super.key,
    required this.name,
    required this.messages,
    required this.controller,
    required this.onSend,
    required this.onClose,
    this.focusNode,
  });

  final String name;
  final List<InCallMessage> messages;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String> onSend;
  final VoidCallback onClose;

  /// The drawer covers the lower half of the screen: the sheet top is 422 on the 844 frame.
  static double heightOf(BuildContext context) => MediaQuery.sizeOf(context).height / 2;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = MediaQuery.paddingOf(context).bottom;
    // The composer row ends 8 px above the home inset (frame: input 746 to 802, inset 34 + 8).
    final inset = bottom == 0 ? 34.0 : bottom;
    final composerBottom = inset + 8;
    return SizedBox(
      height: heightOf(context) - 34 + inset,
      child: FrnduSheet(
        child: Stack(
          children: [
            Positioned(
              left: 24,
              right: 72,
              top: 24,
              child: Semantics(header: true, child: FText(l.inCallChatWith(name), style: AppText.h4, maxLines: 1)),
            ),
            Positioned(
              right: 12,
              top: 10,
              child: TopBarButton(
                glyph: LucideGlyph.x,
                onTap: onClose,
                semanticLabel: l.inCallClose,
                look: TopBarButtonLook.bare,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 70,
              bottom: composerBottom + 56 + 8,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                physics: const ClampingScrollPhysics(),
                children: [
                  for (final m in messages) ...[_Bubble(message: m), const SizedBox(height: 8)],
                ],
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: composerBottom,
              height: 56,
              child: Row(
                children: [
                  Expanded(
                    child: FrnduTextInput(
                      controller: controller,
                      focusNode: focusNode ?? FocusNode(),
                      hint: l.inCallTypeMessage,
                      semanticLabel: l.inCallTypeMessage,
                      textInputAction: TextInputAction.send,
                      onSubmitted: onSend,
                    ),
                  ),
                  const SizedBox(width: 16),
                  ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) {
                      final text = controller.text.trim();
                      return Semantics(
                        button: true,
                        enabled: text.isNotEmpty,
                        label: l.inCallSend,
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: text.isEmpty ? null : () => onSend(text),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: text.isEmpty ? AppColors.disabledButton : AppColors.blue,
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
    );
  }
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
