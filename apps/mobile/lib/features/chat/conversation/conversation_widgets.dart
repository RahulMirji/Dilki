import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_models.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/buttons/link_row.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/caret.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _semi = FStyle(size: 13, weight: FontWeight.w600, lineHeight: 19);

/// `chat_header()`: back, the avatar and name with the online dot, the call buttons (users
/// only) and the overflow, over a Card Border divider at its bottom. 57 high under the status
/// bar. Without a [peer] (loading, error) only the back button shows.
class ChatHeader extends StatelessWidget {
  const ChatHeader({
    super.key,
    required this.onBack,
    this.peer,
    this.photo,
    this.hostView = false,
    this.onProfile,
    this.onVoiceCall,
    this.onVideoCall,
    this.onMore,
  });

  final VoidCallback onBack;
  final ChatPeer? peer;
  final ImageProvider? photo;
  final bool hostView;
  final VoidCallback? onProfile;
  final VoidCallback? onVoiceCall;
  final VoidCallback? onVideoCall;
  final VoidCallback? onMore;

  static const height = 57.0;
  static const _name = FStyle(size: 16, weight: FontWeight.w700, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final peer = this.peer;
    final calls = peer != null && !hostView;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          Positioned(
            left: 12,
            top: 4,
            child: TopBarButton(
              glyph: LucideGlyph.arrowLeft,
              onTap: onBack,
              semanticLabel: l.back,
              look: TopBarButtonLook.bare,
            ),
          ),
          if (peer != null) ...[
            Positioned(
              left: 60,
              top: 4,
              right: calls ? 156 : 60,
              child: Tap(
                label: l.chatConvOpenProfile(peer.name),
                onTap: onProfile,
                child: SizedBox(
                  height: 48,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 4,
                        top: 4,
                        // A photo is drawn without the avatar's ring (`host_photo(r_all=20)`).
                        child: photo != null
                            ? ClipOval(
                                child: SizedBox.square(dimension: 40, child: HostPhoto(image: photo)),
                              )
                            : DilkiAvatar(size: 40, initial: _initial(peer.name)),
                      ),
                      Positioned(left: 56, right: 0, top: 0, child: LineText(peer.name, style: _name, baseline: 21)),
                      if (peer.online) ...[
                        Positioned(
                          left: 56,
                          top: 33,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(color: AppColors.success, shape: BoxShape.circle),
                          ),
                        ),
                        Positioned(
                          left: 70,
                          right: 0,
                          top: 0,
                          child: LineText(l.chatConvOnline, style: AppText.caption, baseline: 41),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (calls) ...[
              // The call buttons keep their distance from the right edge (x 234 and 282 of 390).
              Positioned(
                right: 108,
                top: 4,
                child: TopBarButton(
                  glyph: LucideGlyph.phone,
                  onTap: onVoiceCall,
                  semanticLabel: l.chatConvVoiceCall,
                  look: TopBarButtonLook.bare,
                  color: AppColors.blue,
                ),
              ),
              Positioned(
                right: 60,
                top: 4,
                child: TopBarButton(
                  glyph: LucideGlyph.video,
                  onTap: onVideoCall,
                  semanticLabel: l.chatConvVideoCall,
                  look: TopBarButtonLook.bare,
                  color: AppColors.blue,
                ),
              ),
            ],
            Positioned(
              right: 12,
              top: 4,
              child: TopBarButton(
                glyph: LucideGlyph.moreVertical,
                onTap: onMore,
                semanticLabel: l.chatConvMore,
                look: TopBarButtonLook.bare,
              ),
            ),
          ],
          const Positioned(left: 0, right: 0, bottom: 0, height: 1, child: ColoredBox(color: AppColors.cardBorder)),
        ],
      ),
    );
  }

  static String? _initial(String name) {
    final c = name.characters;
    return c.isEmpty ? null : c.first.toUpperCase();
  }
}

/// `quota_bar()`: Blue Tint, radius 12, 36 high; the icon turns Warning with 2 or fewer left.
class QuotaBar extends StatelessWidget {
  const QuotaBar({super.key, required this.quota});

  final ChatQuota quota;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = l.chatConvQuotaLeft(quota.freeLeft, quota.freeLimit);
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: 36),
        decoration: BoxDecoration(color: AppColors.blueTint, borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LucideIcon(
              LucideGlyph.messageCircle,
              size: 20,
              color: quota.freeLeft <= 2 ? AppColors.warning : AppColors.blue,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: BaselineBox(
                baseline: 15,
                style: _semi,
                child: FText(text, style: _semi),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `day_sep()`: a White pill, 24 high, the label 12/600 Slate on the baseline 16.
class DayPill extends StatelessWidget {
  const DayPill({super.key, required this.label});

  final String label;

  static const _style = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18, color: AppColors.slate);

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      header: true,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(12)),
        child: BaselineBox(
          baseline: 16,
          style: _style,
          child: FText(label, style: _style, maxLines: 1),
        ),
      ),
    ),
  );
}

/// `bubble()`: sent Blue with White text on the right, received White with a Card Border on
/// the left; radius 18, at most 256 wide, Body text 16 px in and 10 px down. A sent message
/// has its status line under it; a failed one retries on tap.
class MessageBubble extends StatelessWidget {
  const MessageBubble({super.key, required this.message, this.onRetry});

  final ChatMessage message;
  final VoidCallback? onRetry;

  static const maxWidth = 256.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final mine = message.fromMe;
    final bubble = Container(
      constraints: const BoxConstraints(maxWidth: maxWidth),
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
      child: FText(
        message.text,
        style: AppText.body,
        color: mine ? AppColors.white : AppColors.navy,
        textWidthBasis: TextWidthBasis.longestLine,
      ),
    );
    final column = Column(
      crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        bubble,
        if (mine) StatusLine(status: message.status),
      ],
    );
    final failed = message.status == MessageStatus.failed;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: failed && onRetry != null
            ? Tap(label: l.chatConvRetryLabel(message.text), onTap: onRetry, child: column)
            : MergeSemantics(child: column),
      ),
    );
  }
}

/// The 22 px line under a sent bubble: a 16 px icon 4 px down, 4 px gap, the label 12/500 on
/// the baseline 16, ending at the bubble's right edge.
class StatusLine extends StatelessWidget {
  const StatusLine({super.key, required this.status});

  final MessageStatus status;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (glyph, color, label) = switch (status) {
      MessageStatus.sending => (LucideGlyph.clock, AppColors.slate, l.chatConvStatusSending),
      MessageStatus.sent => (LucideGlyph.check, AppColors.slate, l.chatConvStatusSent),
      MessageStatus.delivered => (LucideGlyph.checkCheck, AppColors.slate, l.chatConvStatusDelivered),
      MessageStatus.read => (LucideGlyph.checkCheck, AppColors.blue, l.chatConvStatusRead),
      MessageStatus.failed => (LucideGlyph.alertCircle, AppColors.error, l.chatConvStatusFailed),
    };
    return SizedBox(
      height: 22,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LucideIcon(glyph, size: 16, color: color),
          ),
          const SizedBox(width: 4),
          BaselineBox(
            baseline: 16,
            style: AppText.caption,
            child: FText(label, style: AppText.caption, color: color, maxLines: 1),
          ),
        ],
      ),
    );
  }
}

/// `typing_bubble()`: a 72 x 40 received bubble with three Tertiary dots fading to the right.
class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 24),
    child: Align(
      alignment: Alignment.centerLeft,
      child: Semantics(
        liveRegion: true,
        label: label,
        child: Container(
          width: 72,
          height: 40,
          decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(18)),
          foregroundDecoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.cardBorder, strokeAlign: BorderSide.strokeAlignCenter),
          ),
          padding: const EdgeInsets.only(left: 16),
          child: Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: AppColors.tertiary.withValues(alpha: 1 - i * 0.25),
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

/// The low balance card over the composer: Coral Tint, radius 16, the gem, the message 13/600
/// and the Blue Recharge pill.
class LowBalanceCard extends StatelessWidget {
  const LowBalanceCard({super.key, required this.onRecharge});

  final VoidCallback onRecharge;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      decoration: BoxDecoration(color: AppColors.coralTint, borderRadius: BorderRadius.circular(16)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 16, top: 18, right: 8),
            child: LucideIcon(LucideGlyph.gem, size: 20, color: AppColors.blue),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                liveRegion: true,
                child: BaselineBox(
                  baseline: 33,
                  style: _semi,
                  child: FText(l.chatConvLowBalance, style: _semi),
                ),
              ),
            ),
          ),
          Tap(
            label: l.chatConvRecharge,
            onTap: onRecharge,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 12, 12),
              child: Container(
                height: 32,
                constraints: const BoxConstraints(minWidth: 80),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(16)),
                child: BaselineBox(
                  baseline: 21,
                  style: _semi,
                  child: FText(l.chatConvRecharge, style: _semi, color: AppColors.white, align: TextAlign.center),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// How the composer looks.
enum ComposerMode { enabled, disabled, pending, blocked }

/// `composer()`: the input (48 high, radius 24) and the send circle 16 px under the area's
/// top, or a note instead of them (a pending request; a block with its Unblock link), on the
/// app background.
class Composer extends StatelessWidget {
  const Composer({
    super.key,
    required this.mode,
    required this.controller,
    required this.focusNode,
    required this.onSend,
    this.note,
    this.onUnblock,
  });

  final ComposerMode mode;
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSend;

  /// The pending note, or the blocked note.
  final String? note;
  final VoidCallback? onUnblock;

  static const _input = 48.0;

  /// The note variants keep the area as tall as the input variant (16 + 48 + 8).
  static const _noteHeight = 72.0;

  /// The space under the input: 16 px above the keyboard, else 8 px into the bottom safe area.
  static double _bottom(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return keyboard > 0 ? keyboard + 16 : MediaQuery.paddingOf(context).bottom + 8;
  }

  /// The height the composer takes at the bottom of the screen in [mode] (with the keyboard
  /// when it is open): the thread behind it keeps this much room at its end.
  static double heightOf(BuildContext context, ComposerMode mode) => switch (mode) {
    ComposerMode.pending || ComposerMode.blocked => _noteHeight + MediaQuery.paddingOf(context).bottom,
    _ => 16 + _input + _bottom(context),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final bottom = _bottom(context);
    final Widget content = switch (mode) {
      ComposerMode.pending => Padding(
        padding: const EdgeInsets.fromLTRB(35, 30, 35, 0),
        child: SizedBox(
          width: double.infinity,
          child: Semantics(
            liveRegion: true,
            child: FText(note!, style: AppText.notice, align: TextAlign.center),
          ),
        ),
      ),
      ComposerMode.blocked => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BaselineBox(
              baseline: 18,
              style: AppText.notice,
              child: FText(note!, style: AppText.notice, align: TextAlign.center),
            ),
            // The link row starts 24 px under the band top.
            SizedBox(height: 24 - 18 + AppText.notice.baselineInLine - AppText.notice.lineHeight),
            LinkRow(label: l.chatConvUnblock, onTap: onUnblock),
          ],
        ),
      ),
      _ => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final enabled = mode == ComposerMode.enabled;
          final canSend = enabled && controller.text.trim().isNotEmpty;
          return Row(
            children: [
              const SizedBox(width: 24),
              Expanded(
                child: _ComposerInput(
                  controller: controller,
                  focusNode: focusNode,
                  enabled: enabled,
                  onSubmitted: canSend ? onSend : null,
                ),
              ),
              const SizedBox(width: 16),
              Semantics(
                button: true,
                enabled: canSend,
                label: l.chatConvSend,
                onTap: canSend ? onSend : null,
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: canSend ? onSend : null,
                  child: Container(
                    width: _input,
                    height: _input,
                    decoration: BoxDecoration(
                      color: canSend ? AppColors.blue : AppColors.disabledButton,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const LucideIcon(LucideGlyph.send, color: AppColors.white),
                  ),
                ),
              ),
              const SizedBox(width: 24),
            ],
          );
        },
      ),
    };
    final inset = MediaQuery.paddingOf(context).bottom;
    // The composer sits on the app background with nothing painted behind it; the thread runs
    // on behind it to the bottom edge.
    return Padding(
      padding: switch (mode) {
        ComposerMode.pending || ComposerMode.blocked => EdgeInsets.only(bottom: inset),
        _ => EdgeInsets.only(top: 16, bottom: bottom),
      },
      child: mode == ComposerMode.pending || mode == ComposerMode.blocked
          ? ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _noteHeight),
              child: content,
            )
          : content,
    );
  }
}

/// `input_box(h=48)`: frosted with the `sh-card` shadow while empty and idle, a 2 px Blue rim
/// while focused; disabled it is White 35% with a White 60% outline.
class _ComposerInput extends StatelessWidget {
  const _ComposerInput({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final VoidCallback? onSubmitted;

  static const _height = 48.0;
  static const _baseline = 30.0;
  static const maxLength = 1000;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final textTop = _baseline - AppText.input.baselineInLine;
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focusNode]),
      builder: (context, _) {
        final empty = controller.text.isEmpty;
        final focused = enabled && focusNode.hasFocus;
        return SizedBox(
          height: _height,
          child: CustomPaint(
            painter: _InputPainter(shadow: empty && !focused && enabled, focused: focused, disabled: !enabled),
            child: Padding(
              padding: EdgeInsets.only(left: 16, right: 16, top: textTop),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  if (empty)
                    IgnorePointer(
                      child: FText(
                        l.chatConvHint,
                        style: AppText.inputHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  Transform.translate(
                    offset: Offset(0, AppText.input.paintShift),
                    child: Semantics(
                      label: l.chatConvMessageField,
                      child: TextField(
                        contextMenuBuilder: buildSelectionToolbar,
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        style: AppText.input.textStyle(color: enabled ? AppColors.navy : AppColors.disabledText),
                        strutStyle: AppText.input.strut,
                        showCursor: false,
                        decoration: const InputDecoration.collapsed(hintText: null),
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.send,
                        textCapitalization: TextCapitalization.sentences,
                        onSubmitted: (_) => onSubmitted?.call(),
                        inputFormatters: [LengthLimitingTextInputFormatter(maxLength)],
                        maxLines: 1,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: FieldCaret(
                      controller: controller,
                      focusNode: focusNode,
                      style: AppText.input,
                      top: _height / 2 - BlinkingCaret.height / 2 - textTop,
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
}

class _InputPainter extends CustomPainter {
  const _InputPainter({required this.shadow, required this.focused, required this.disabled});

  final bool shadow;
  final bool focused;
  final bool disabled;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = size.height / 2;
    if (disabled) {
      canvas.drawRRect(svgRRect(rect, r), Paint()..color = AppColors.white.withValues(alpha: 0.35));
      canvas.drawRRect(
        svgRRect(rect, r),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = AppColors.white.withValues(alpha: 0.6),
      );
      return;
    }
    paintGlass(canvas, svgRRect(rect, r), shadow: shadow);
    if (focused) {
      canvas.drawRRect(
        svgRRect(rect.deflate(1), r),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.blue,
      );
    }
  }

  @override
  bool shouldRepaint(_InputPainter old) => old.shadow != shadow || old.focused != focused || old.disabled != disabled;
}

/// A row of the chat sheets (`overflow_sheet()`): 56 high, a 24 px icon at x 24, the label
/// 15/500 at x 60 on the baseline 33.
class ChatSheetRow extends StatelessWidget {
  const ChatSheetRow({super.key, required this.label, required this.glyph, required this.onTap, this.color});

  final String label;
  final LucideGlyph glyph;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.navy;
    return Tap(
      label: label,
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(left: 24, top: 16),
              child: LucideIcon(glyph, color: c),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: LineText(label, style: AppText.bodyMedium, baseline: 33, color: c),
            ),
            const SizedBox(width: 24),
          ],
        ),
      ),
    );
  }
}

/// A chat sheet: an optional H3 [title] 24 px under the top, then the [rows], above the home
/// indicator.
class ChatSheet extends StatelessWidget {
  const ChatSheet({super.key, required this.rows, this.title});

  final List<Widget> rows;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return DilkiSheet(
      child: Padding(
        padding: EdgeInsets.only(top: 24, bottom: 24 + MediaQuery.paddingOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Semantics(header: true, child: FText(title, style: AppText.h3)),
              ),
              const SizedBox(height: 8),
            ],
            ...rows,
          ],
        ),
      ),
    );
  }
}
