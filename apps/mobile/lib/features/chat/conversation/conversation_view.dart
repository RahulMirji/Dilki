import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_widgets.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_models.dart';
import 'package:dilki_mobile/features/wallet/diamond_amount.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// 28 Chat Conversation, drawn from one [ConvState]: the header, the banners (quota, quota used
/// up, host not accepting, offline), the thread with day pills and statuses, the typing
/// indicator, and the composer in the mode the thread allows.
class ConversationView extends StatelessWidget {
  const ConversationView({
    super.key,
    required this.state,
    required this.online,
    required this.today,
    required this.controller,
    required this.focusNode,
    required this.onBack,
    required this.onProfile,
    required this.onVoiceCall,
    required this.onVideoCall,
    required this.onMore,
    required this.onSend,
    required this.onRetry,
    required this.onRecharge,
    required this.onUnblock,
    required this.onRetryLoad,
    required this.onNearTop,
    this.photo,
    this.scrollController,
  });

  final ConvState state;
  final bool online;

  /// The local date of today (day pills).
  final DateTime today;
  final TextEditingController controller;
  final FocusNode focusNode;
  final ImageProvider? photo;
  final VoidCallback onBack;
  final VoidCallback onProfile;
  final VoidCallback onVoiceCall;
  final VoidCallback onVideoCall;
  final VoidCallback onMore;
  final VoidCallback onSend;
  final ValueChanged<ChatMessage> onRetry;
  final VoidCallback onRecharge;
  final VoidCallback onUnblock;
  final VoidCallback onRetryLoad;
  final VoidCallback onNearTop;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final s = state;
    final ready = s is ConvReady ? s : null;
    final meta = ready?.meta;
    final Widget body = switch (s) {
      ConvLoading() => Semantics(label: l.chatConvLoading, child: const _LoadingThread()),
      ConvFailed(:final failure) => FailureStateRegion(
        child: FailureStateCard(
          title: l.chatConvErrorTitle,

          failure: failure,
          online: online,
          onRetry: onRetryLoad,
          retryLabel: l.chatConvRetry,
          onBack: onBack,
        ),
      ),
      final ConvReady r => _Thread(
        state: r,
        online: online,
        today: today,
        onRetry: onRetry,
        onNearTop: onNearTop,
        controller: scrollController,
        endPadding: Composer.heightOf(context, _mode(r)),
      ),
    };
    final composerHeight = ready == null ? 0.0 : Composer.heightOf(context, _mode(ready));
    return DilkiBackground(
      child: NavigationScrollFrame(
        header: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ChatHeader(
              onBack: onBack,
              peer: meta?.peer,
              photo: photo,
              hostView: meta?.viewerIsHost ?? false,
              onProfile: onProfile,
              onVoiceCall: onVoiceCall,
              onVideoCall: onVideoCall,
              onMore: onMore,
            ),
            if (ready != null) _ThreadBanners(state: ready, online: online),
          ],
        ),
        body: ClipRect(child: body),
        controller: scrollController,
        initialHeaderHeight: ChatHeader.height,
        overlays: [
          if (ready != null && ready.meta.state == ChatThreadState.open && ready.meta.balanceTooLow)
            Positioned(
              left: 24,
              right: 24,
              bottom: composerHeight + 16,
              child: LowBalanceCard(onRecharge: onRecharge),
            ),
          if (ready != null) Positioned(left: 0, right: 0, bottom: 0, child: _composer(l, ready)),
        ],
      ),
    );
  }

  static ComposerMode _mode(ConvReady r) => switch (r.meta.state) {
    ChatThreadState.requestPending => r.canSend ? ComposerMode.enabled : ComposerMode.pending,
    ChatThreadState.blocked => r.meta.canUnblock ? ComposerMode.blocked : ComposerMode.disabled,
    ChatThreadState.hostNotAccepting => ComposerMode.disabled,
    ChatThreadState.open => r.canSend ? ComposerMode.enabled : ComposerMode.disabled,
  };

  Widget _composer(AppLocalizations l, ConvReady r) {
    final mode = _mode(r);
    final note = switch (mode) {
      ComposerMode.pending => l.chatConvPendingComposer(r.meta.peer.name),
      ComposerMode.blocked => l.chatConvBlockedNote,
      _ => null,
    };
    return Composer(
      mode: mode,
      note: note,
      controller: controller,
      focusNode: focusNode,
      onSend: onSend,
      onUnblock: onUnblock,
    );
  }
}

/// The banners and the thread. The banners stay put; the thread scrolls under them, anchored
/// to its newest message once it is longer than the screen, and runs on behind the composer.
class _Thread extends StatelessWidget {
  const _Thread({
    required this.state,
    required this.online,
    required this.today,
    required this.onRetry,
    required this.onNearTop,
    required this.controller,
    required this.endPadding,
  });

  final ConvReady state;
  final bool online;
  final DateTime today;
  final ValueChanged<ChatMessage> onRetry;
  final VoidCallback onNearTop;
  final ScrollController? controller;

  /// The composer's height: the thread's end stays 8 px above it.
  final double endPadding;

  static const _pendingStyle = FStyle(size: 13, weight: FontWeight.w500, lineHeight: 19, color: AppColors.slate);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final items = _items(context, l);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 && n.metrics.maxScrollExtent - n.metrics.pixels < 400) onNearTop();
        return false;
      },
      child: Align(
        alignment: Alignment.topCenter,
        // Reversed so a long thread opens on its newest message and stays there as the
        // keyboard opens; shrink-wrapped so a short one starts at the top.
        child: ListView(
          controller: controller,
          reverse: true,
          shrinkWrap: true,
          padding: EdgeInsets.only(top: NavigationScrollInsets.topOf(context), bottom: 8 + endPadding),
          children: items.reversed.toList(),
        ),
      ),
    );
  }

  List<Widget> _items(BuildContext context, AppLocalizations l) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateFormat = DateFormat.yMMMd(locale);
    final out = <Widget>[];
    if (state.loadingOlder) {
      out.add(
        Semantics(
          liveRegion: true,
          label: l.chatConvLoading,
          child: const SizedBox(
            height: 40,
            child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
          ),
        ),
      );
    }
    DateTime? day;
    final messages = state.messages;
    if (messages.isEmpty) {
      out
        ..add(DayPill(label: l.chatConvToday))
        ..add(
          Padding(
            // Mid-screen on the frame (disc centre y 420 of 844): a taller or shorter screen moves
            // it by half the difference.
            padding: EdgeInsets.fromLTRB(24, 189 + (MediaQuery.sizeOf(context).height - 844) / 2, 24, 0),
            child: EmptyState(
              glyph: LucideGlyph.messageCircle,
              title: l.chatConvEmptyTitle(state.meta.peer.name),
              body: l.chatConvEmptyBody,
            ),
          ),
        );
      return out;
    }
    for (final m in messages) {
      final local = m.createdAt.toLocal();
      final d = DateTime(local.year, local.month, local.day);
      if (d != day) {
        if (day != null) out.add(const SizedBox(height: 8));
        day = d;
        final diff = DateTime(today.year, today.month, today.day).difference(d).inDays;
        out
          ..add(
            DayPill(
              label: switch (diff) {
                0 => l.chatConvToday,
                1 => l.chatConvYesterday,
                _ => dateFormat.format(d),
              },
            ),
          )
          ..add(const SizedBox(height: 16));
      } else {
        out.add(const SizedBox(height: 8));
      }
      out.add(MessageBubble(message: m, onRetry: m.status == MessageStatus.failed ? () => onRetry(m) : null));
    }
    if (state.peerTyping) {
      out
        ..add(const SizedBox(height: 8))
        ..add(TypingBubble(label: l.chatConvTyping(state.meta.peer.name)));
    }
    if (state.meta.state == ChatThreadState.requestPending) {
      out.add(
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: BaselineBox(
            baseline: 8 + 16,
            style: _pendingStyle,
            child: Semantics(
              liveRegion: true,
              child: FText(l.chatConvPendingNote(state.meta.peer.name), style: _pendingStyle, align: TextAlign.center),
            ),
          ),
        ),
      );
    }
    return out;
  }
}

/// Skeleton bubbles while the thread loads.
class _LoadingThread extends StatelessWidget {
  const _LoadingThread();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.fromLTRB(24, 16, 24, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(alignment: Alignment.centerLeft, child: Skeleton(width: 200, height: 42, radius: 18)),
        SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child: Skeleton(width: 180, height: 42, radius: 18)),
        SizedBox(height: 8),
        Align(alignment: Alignment.centerLeft, child: Skeleton(width: 240, height: 64, radius: 18)),
        SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child: Skeleton(width: 150, height: 42, radius: 18)),
      ],
    ),
  );
}

class _ThreadBanners extends StatelessWidget {
  const _ThreadBanners({required this.state, required this.online});
  final ConvReady state;
  final bool online;
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final meta = state.meta;
    final quota = meta.quota;
    final banners = <Widget>[];
    var lastIsQuota = false;
    if (meta.freeTest) {
      banners.add(PersistentBanner(message: l.chatFreeTest, glyph: LucideGlyph.messageCircle));
      if (!meta.peer.online) banners.add(PersistentBanner(message: l.chatOfflineDelivery, glyph: LucideGlyph.clock));
    }
    if (quota != null && meta.state != ChatThreadState.hostNotAccepting) {
      final pendingProgress = quota.pendingBlocks > 0
          ? l.chatPaidPendingProgress(quota.pendingDelivered, quota.pendingMessages, quota.pendingBlocks)
          : null;
      if (quota.freeLeft > 0) {
        banners.add(QuotaBar(quota: quota));
        if (pendingProgress != null) banners.add(PersistentBanner(message: pendingProgress, glyph: LucideGlyph.clock));
        lastIsQuota = true;
      } else {
        final blockPrice = quota.pricePerBlockDiamonds > 0
            ? l.chatPaidBlockPrice(quota.pricePerBlockDiamonds, quota.messagesPerBlock)
            : null;
        banners.add(
          PersistentBanner(
            message: blockPrice != null
                ? pendingProgress != null
                      ? '$blockPrice · $pendingProgress'
                      : quota.blockSent > 0
                      ? '$blockPrice · ${l.chatPaidBlockProgress(quota.blockDelivered, quota.messagesPerBlock)}'
                      : blockPrice
                : quota.pricePaise == null
                ? l.chatConvQuotaUsed(quota.pricePerMessage)
                : l.chatPaidMessagePrice(
                    rupeeAmount(quota.pricePaise!, locale: Localizations.localeOf(context).toLanguageTag()),
                  ),
            variant: BannerVariant.warning,
            glyph: blockPrice != null || quota.pricePaise == null ? LucideGlyph.gem : LucideGlyph.messageCircle,
          ),
        );
      }
    }
    if (meta.state == ChatThreadState.hostNotAccepting || (meta.state == ChatThreadState.blocked && !meta.canUnblock)) {
      banners.add(PersistentBanner(message: l.chatConvHostNotAccepting, glyph: LucideGlyph.messageCircle));
      lastIsQuota = false;
    }
    if (!online) {
      banners.add(PersistentBanner(message: l.chatConvOffline, variant: BannerVariant.offline));
      lastIsQuota = false;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (banners.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 11, 24, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < banners.length; i++) ...[
                  if (i > 0) SizedBox(height: banners[i - 1] is QuotaBar ? 16 : 12),
                  banners[i],
                ],
              ],
            ),
          ),
        SizedBox(height: banners.isEmpty ? 11 : (lastIsQuota ? 16 : 12)),
      ],
    );
  }
}
