import 'dart:async';
import 'dart:math' as math;

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_effects.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/chat/data/chat_models.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_controller.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/failure_state_card.dart';
import 'package:dilki_mobile/shared/widgets/feedback/persistent_banner.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/layout/empty_state.dart';
import 'package:dilki_mobile/shared/widgets/layout/pull_to_refresh.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;

/// Resolves an API image URL (null when there is none).
typedef ChatImage = ImageProvider? Function(String? url);

/// 27 Chat List (`s27()` in `_gen/screens_g.py`): the T2 title, the optional offline and
/// banner, the search field, the tabs and the list of the selected tab, clipped 98 px
/// above the bottom. The tab bar belongs to the app shell (00), which draws it over this view.
class ChatListView extends StatelessWidget {
  const ChatListView({
    super.key,
    required this.state,
    required this.deviceOnline,
    required this.now,
    required this.image,
    required this.searchController,
    required this.searchFocus,
    required this.onQuery,
    required this.onTab,
    required this.onChat,
    required this.onSwipe,
    required this.onMute,
    required this.onDelete,
    required this.onAccept,
    required this.onDecline,
    required this.onTurnOn,
    required this.onExplore,
    required this.onRetry,
    required this.onRefresh,
    required this.onNearEnd,
    this.scrollController,
    this.onRequestPreference,
    this.showNotices = true,
  });

  final ChatListState state;
  final bool deviceOnline;

  /// The wall clock, for Today, Yesterday and weekday times.
  final DateTime now;
  final ChatImage image;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final ValueChanged<String> onQuery;
  final ValueChanged<ChatListTab> onTab;
  final ValueChanged<ChatSummary> onChat;

  /// Shows the swipe actions of a conversation, or hides them (null).
  final ValueChanged<String?> onSwipe;
  final ValueChanged<ChatSummary> onMute;
  final ValueChanged<ChatSummary> onDelete;
  final ValueChanged<ChatRequest> onAccept;
  final ValueChanged<ChatRequest> onDecline;
  final VoidCallback onTurnOn;
  final VoidCallback onExplore;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;
  final VoidCallback onNearEnd;
  final ScrollController? scrollController;
  final ValueChanged<bool>? onRequestPreference;
  final bool showNotices;

  static const contentTop = 103.0;

  /// The list runs under the floating tab bar to the bottom edge (`clip=(103, 844)`).
  static const contentBottomInset = 0.0;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final requests = state.requests;
    final pending = state.host && requests is RequestsLoaded ? requests.requests.items.length : 0;
    final number = NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag());
    return DilkiBackground(
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: contentTop,
            bottom: contentBottomInset,
            child: ClipRect(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  if (!deviceOnline) ...[
                    _pad(PersistentBanner(message: l.chatListOffline, variant: BannerVariant.offline)),
                    const SizedBox(height: 12),
                  ],
                  _pad(
                    DilkiTextInput(
                      controller: searchController,
                      focusNode: searchFocus,
                      hint: l.chatListSearchHint,
                      semanticLabel: l.chatListSearchHint,
                      leadingGlyph: LucideGlyph.search,
                      textInputAction: TextInputAction.search,
                      onChanged: onQuery,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _pad(
                    _Tabs(
                      items: [
                        (ChatListTab.chats, l.chatListTabChats),
                        (ChatListTab.requests, l.chatListTabRequests),
                        if (showNotices) (ChatListTab.notices, l.chatListTabNotices),
                      ],
                      selected: state.tab,
                      onSelect: onTab,
                      badges: {
                        if (pending > 0)
                          ChatListTab.requests: pending > 99 ? l.navBadgeOverflow : number.format(pending),
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _body(context)),
                ],
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: MediaQuery.paddingOf(context).top,
            child: DilkiTopBar(largeTitle: l.chatListTitle),
          ),
        ],
      ),
    );
  }

  static Widget _pad(Widget child) => Padding(padding: const EdgeInsets.symmetric(horizontal: 24), child: child);

  Widget _body(BuildContext context) {
    final l = AppLocalizations.of(context);
    switch (state.tab) {
      case ChatListTab.chats:
        return switch (state.chats) {
          PagedLoading() => Semantics(label: l.chatListLoading, child: const _SkeletonRows()),
          PagedFailed(:final failure) => _ErrorBlock(failure: failure, online: deviceOnline, onRetry: onRetry),
          PagedLoaded(:final items) when items.isEmpty && state.searching => _Still(
            top: 150 - 40,
            child: EmptyState(
              glyph: LucideGlyph.search,
              title: l.chatListNoResultsTitle,
              body: l.chatListNoResultsBody,
            ),
          ),
          PagedLoaded(:final items) when items.isEmpty => _Still(
            top: 170 - 40,
            child: EmptyState(
              glyph: LucideGlyph.messageCircle,
              title: l.chatListEmptyTitle,
              body: state.host ? l.chatListHostEmptyBody : l.chatListEmptyBody,
              // The button's top is 330 below the list top; the body ends 296 below it.
              actionGap: 330 - 296,
              actions: [
                if (!state.host)
                  Center(
                    child: SizedBox(
                      width: 196,
                      child: DilkiButton(
                        label: l.chatListExplore,
                        kind: DilkiButtonKind.secondary,
                        onPressed: onExplore,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          final PagedLoaded<ChatSummary> b => _Scroll(
            view: this,
            loadingMore: b.loadingMore,
            children: [
              for (final chat in b.items)
                _ChatRow(
                  key: ValueKey('chat:${chat.id}'),
                  chat: chat,
                  host: state.host,
                  time: _time(l, context, chat.lastMessage?.at),
                  image: image(chat.peer.photoUrl),
                  open: state.openSwipe == chat.id,
                  onTap: () => state.openSwipe != null ? onSwipe(null) : onChat(chat),
                  onSwipe: (open) => onSwipe(open ? chat.id : null),
                  onMute: () => onMute(chat),
                  onDelete: () => onDelete(chat),
                ),
            ],
          ),
        };
      case ChatListTab.notices:
        return switch (state.notices) {
          PagedLoading() => Semantics(label: l.chatListLoading, child: const _SkeletonRows()),
          PagedFailed(:final failure) => _ErrorBlock(
            title: l.chatNoticesLoadFailedTitle,
            failure: failure,
            online: deviceOnline,
            onRetry: onRetry,
          ),
          PagedLoaded(:final items) when items.isEmpty => _Still(
            top: 170 - 40,
            child: EmptyState(
              glyph: LucideGlyph.bell,
              title: l.chatListNoticesEmptyTitle,
              body: l.chatListNoticesEmptyBody,
            ),
          ),
          final PagedLoaded<SystemNotice> b => _Scroll(
            view: this,
            loadingMore: b.loadingMore,
            children: [
              for (final n in b.items)
                Padding(
                  padding: const EdgeInsets.only(left: 24, right: 24, bottom: 12),
                  child: _NoticeCard(notice: n, time: _time(l, context, n.createdAt)!),
                ),
            ],
          ),
        };
      case ChatListTab.requests:
        if (!state.host) {
          return _Still(
            top: 170 - 40,
            child: EmptyState(glyph: LucideGlyph.mail, title: l.chatListRequestsEmptyTitle),
          );
        }
        return switch (state.requests) {
          RequestsFailed(:final failure) => _ErrorBlock(
            title: l.chatRequestsLoadFailedTitle,
            failure: failure,
            online: deviceOnline,
            onRetry: onRetry,
          ),
          RequestsLoaded(:final requests) when requests.items.isEmpty => _Still(
            top: 170 - 40,
            child: EmptyState(
              glyph: LucideGlyph.mail,
              title: l.chatListRequestsEmptyTitle,
              body: l.chatListRequestsEmptyBody,
            ),
          ),
          RequestsLoaded(:final requests, :final busy) => _Scroll(
            view: this,
            loadingMore: false,
            children: [
              for (final r in requests.items)
                _RequestCard(
                  key: ValueKey('request:${r.id}'),
                  request: r,
                  time: _time(l, context, r.createdAt)!,
                  image: image(r.user.photoUrl),
                  busy: busy.contains(r.id),
                  onAccept: () => onAccept(r),
                  onDecline: () => onDecline(r),
                ),
              SizedBox(
                height: 28,
                child: LineText(
                  l.chatListRequestsExpire(requests.expiryDays),
                  style: AppText.caption,
                  baseline: 14,
                  color: AppColors.tertiary,
                  align: TextAlign.center,
                ),
              ),
            ],
          ),
          _ => Semantics(label: l.chatListLoading, child: const _SkeletonRows()),
        };
    }
  }

  /// Today: the time; yesterday: "Yesterday"; this week: the weekday; older: the date.
  String? _time(AppLocalizations l, BuildContext context, DateTime? at) {
    if (at == null) return null;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final days = today.difference(day).inDays;
    if (days <= 0) return DateFormat('h:mm a', locale).format(at);
    if (days == 1) return l.chatListYesterday;
    if (days < 7) return DateFormat('EEE', locale).format(at);
    return DateFormat('d MMM', locale).format(at);
  }
}

/// A block that does not scroll (empty and error states), [top] below the list top on the 844
/// frame. The states sit mid-screen, so a taller or shorter screen moves them by half the
/// difference and they stay centred.
class _Still extends StatelessWidget {
  const _Still({required this.top, required this.child});

  final double top;
  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const ClampingScrollPhysics(),
    padding: EdgeInsets.fromLTRB(24, math.max(0, top + (MediaQuery.sizeOf(context).height - 844) / 2), 24, 16),
    child: child,
  );
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({this.title, required this.failure, required this.online, required this.onRetry});
  final String? title;

  final AppFailure? failure;
  final bool online;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: DilkiBottomNav.occupiedHeight(MediaQuery.paddingOf(context).bottom)),
      child: FailureStateRegion(
        child: FailureStateCard(
          title: title ?? l.chatListErrorTitle,

          failure: failure,
          online: online,
          onRetry: onRetry,
          retryLabel: l.chatListRetry,
        ),
      ),
    );
  }
}

/// The scrolling list of a tab: pull past the top by 64 px to refresh, [ChatListView.onNearEnd]
/// 400 px before the end.
class _Scroll extends StatelessWidget {
  const _Scroll({required this.view, required this.loadingMore, required this.children});

  final ChatListView view;
  final bool loadingMore;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return PullToRefreshListener(
      onRefresh: view.onRefresh,
      onNearEnd: view.onNearEnd,
      child: ListView(
        controller: view.scrollController,
        // Room to scroll the last row clear of the floating bar.
        padding: const EdgeInsets.only(bottom: 98),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          ...children,
          if (loadingMore)
            Semantics(
              liveRegion: true,
              label: l.chatListLoadingMore,
              child: const SizedBox(
                height: 48,
                child: Center(child: DilkiSpinner(color: AppColors.blue, radius: 10)),
              ),
            ),
          // Room under the last row so it can scroll clear of the tab bar.
          const SizedBox(height: 120),
        ],
      ),
    );
  }
}

/// SegmentedTabs (`seg_tabs()`) with the Coral count badge after a label (`badges=`): the label
/// sits 10 px left of the segment centre and the 18 px disc 5 px after it.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.items, required this.selected, required this.onSelect, required this.badges});

  final List<(ChatListTab, String)> items;
  final ChatListTab selected;
  final ValueChanged<ChatListTab> onSelect;
  final Map<ChatListTab, String> badges;

  static const _count = FStyle(size: 11, weight: FontWeight.w700, lineHeight: 14);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Glass(
        radius: 24,
        shadow: false,
        opacity: 0.5,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              for (final (value, label) in items)
                Expanded(
                  child: Tap(
                    label: badges[value] == null ? label : '$label, ${badges[value]}',
                    selected: value == selected,
                    onTap: () => onSelect(value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: CustomPaint(
                        painter: value == selected ? const _SegmentPainter() : null,
                        child: SizedBox.expand(child: _label(label, badges[value], value == selected)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String label, String? badge, bool on) {
    final text = LineText(
      label,
      style: AppText.label,
      baseline: 25,
      color: on ? AppColors.blue : AppColors.slate,
      align: TextAlign.center,
    );
    if (badge == null) return text;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 3 + label + 5 + 18 puts the label's centre 10 px left of the segment's.
        const SizedBox(width: 3),
        Flexible(child: text),
        const SizedBox(width: 5),
        Padding(
          padding: const EdgeInsets.only(top: 20 - 9),
          child: Container(
            constraints: const BoxConstraints(minWidth: 18),
            height: 18,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: AppColors.coral, borderRadius: BorderRadius.circular(9)),
            child: LineText(badge, style: _count, baseline: 13, color: AppColors.white, align: TextAlign.center),
          ),
        ),
      ],
    );
  }
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rr = svgRRect(Offset.zero & size, size.height / 2);
    paintSvgShadow(canvas, rr, AppShadows.small);
    canvas.drawRRect(rr, Paint()..color = AppColors.white);
  }

  @override
  bool shouldRepaint(_SegmentPainter oldDelegate) => false;
}

/// A flat conversation row: a 52 px photo, two text lines and a trailing time/count.
/// Swiping left shows Mute and Delete, 72 px each, by moving the row 144 px.
class _ChatRow extends StatefulWidget {
  const _ChatRow({
    super.key,
    required this.chat,
    required this.host,
    required this.time,
    required this.image,
    required this.open,
    required this.onTap,
    required this.onSwipe,
    required this.onMute,
    required this.onDelete,
  });

  final ChatSummary chat;
  final bool host;
  final String? time;
  final ImageProvider? image;
  final bool open;
  final VoidCallback onTap;
  final ValueChanged<bool> onSwipe;
  final VoidCallback onMute;
  final VoidCallback onDelete;

  static const actionsWidth = 144.0;

  @override
  State<_ChatRow> createState() => _ChatRowState();
}

const _rowName = FStyle(size: 16, weight: FontWeight.w600, lineHeight: 24);
const _rowPreview = FStyle(size: 14, weight: FontWeight.w400, lineHeight: 20, color: AppColors.slate);
const _rowTime = FStyle(size: 12, weight: FontWeight.w400, lineHeight: 18);

class _ChatRowState extends State<_ChatRow> {
  double _drag = 0;

  static const _count = FStyle(size: 11, weight: FontWeight.w600, lineHeight: 14);
  static const _actionLabel = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final chat = widget.chat;
    final unread = chat.unreadCount > 0;
    final preview = chat.typing ? l.chatListTyping : chat.lastMessage?.text;
    final time = widget.time;
    final unreadText = chat.unreadCount > 99
        ? l.navBadgeOverflow
        : NumberFormat.decimalPattern(Localizations.localeOf(context).toLanguageTag()).format(chat.unreadCount);
    final row = Stack(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 80),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RowAvatar(key: ValueKey('chat-avatar:${chat.id}'), image: widget.image, name: chat.peer.name),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: FText(
                                    chat.peer.name,
                                    key: ValueKey('chat-name:${chat.id}'),
                                    style: _rowName,
                                    weight: unread ? FontWeight.w700 : FontWeight.w600,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (chat.peer.verified) ...[
                                  const SizedBox(width: 4),
                                  const LucideIcon(LucideGlyph.badgeCheck, size: 16, color: AppColors.blue),
                                ],
                                if (chat.muted) ...[
                                  const SizedBox(width: 4),
                                  const LucideIcon(LucideGlyph.bellOff, size: 14, color: AppColors.tertiary),
                                ],
                              ],
                            ),
                          ),
                          if (time != null) ...[
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 96),
                              child: FText(
                                time,
                                key: ValueKey('chat-time:${chat.id}'),
                                style: _rowTime,
                                color: unread ? AppColors.blue : AppColors.tertiary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                align: TextAlign.end,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: preview == null
                                ? const SizedBox(height: 20)
                                : FText(
                                    preview,
                                    key: ValueKey('chat-preview:${chat.id}'),
                                    style: _rowPreview,
                                    color: chat.typing ? AppColors.blue : AppColors.slate,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                          ),
                          if (unread) ...[
                            const SizedBox(width: 12),
                            Container(
                              key: ValueKey('chat-unread:${chat.id}'),
                              constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                              decoration: BoxDecoration(color: AppColors.blue, borderRadius: BorderRadius.circular(20)),
                              child: FText(unreadText, style: _count, color: AppColors.white, align: TextAlign.center),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 90,
          right: 24,
          bottom: 0,
          child: SizedBox(
            key: ValueKey('chat-divider:${chat.id}'),
            height: 0.5,
            child: const ColoredBox(color: AppColors.border),
          ),
        ),
      ],
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final semanticsLabel = [chat.peer.name, ?preview, ?time, if (unread) l.chatListUnread(chat.unreadCount)].join(', ');
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: chat.muted ? l.chatListUnmute : l.chatListMute): widget.onMute,
        CustomSemanticsAction(label: l.chatListDelete): widget.onDelete,
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _drag = 0,
        onHorizontalDragUpdate: (d) => _drag += d.delta.dx,
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          if (_drag < -24 || v < -300) widget.onSwipe(true);
          if (_drag > 24 || v > 300) widget.onSwipe(false);
        },
        child: ClipRect(
          child: Stack(
            children: [
              if (widget.open)
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: _ChatRow.actionsWidth,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _action(
                        chat.muted ? l.chatListUnmute : l.chatListMute,
                        chat.muted ? LucideGlyph.bell : LucideGlyph.bellOff,
                        AppColors.slate,
                        widget.onMute,
                      ),
                      _action(l.chatListDelete, LucideGlyph.trash2, AppColors.error, widget.onDelete),
                    ],
                  ),
                ),
              TweenAnimationBuilder<double>(
                tween: Tween(end: widget.open ? -_ChatRow.actionsWidth : 0),
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                builder: (context, dx, child) => Transform.translate(offset: Offset(dx, 0), child: child),
                child: Tap(label: semanticsLabel, onTap: widget.onTap, child: row),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _action(String label, LucideGlyph glyph, Color color, VoidCallback onTap) => Tap(
    label: label,
    onTap: onTap,
    child: SizedBox(
      width: 72,
      child: ColoredBox(
        color: color,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LucideIcon(glyph, color: AppColors.white),
              const SizedBox(height: 4),
              FText(
                label,
                style: _actionLabel,
                color: AppColors.white,
                align: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Both inbox roles use the same circular photo and recover to an initial if decoding fails.
class _RowAvatar extends StatelessWidget {
  const _RowAvatar({super.key, required this.image, required this.name, this.size = 52});
  final ImageProvider? image;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final initial = name.characters.firstOrNull?.toUpperCase();
    final fallback = DilkiAvatar(size: size, initial: initial);
    return SizedBox.square(
      dimension: size,
      child: ClipOval(
        child: image == null
            ? fallback
            : Image(
                image: image!,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

/// `notice_card()`: frosted card, the 40 px icon disc, title and time on the baseline 33, the
/// Notice body from 42 and 16 below it.
class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.notice, required this.time});

  final SystemNotice notice;
  final String time;

  static const _title = FStyle(size: 15, weight: FontWeight.w600, lineHeight: 22);

  @override
  Widget build(BuildContext context) {
    final (glyph, bg, fg) = switch (notice.kind) {
      NoticeKind.recharge => (LucideGlyph.gem, AppColors.blueTint, AppColors.blue),
      NoticeKind.verification => (LucideGlyph.badgeCheck, AppColors.blueTint, AppColors.success),
      NoticeKind.safety => (LucideGlyph.shieldCheck, AppColors.coralTint, AppColors.coral),
      NoticeKind.announcement => (LucideGlyph.bell, AppColors.blueTint, AppColors.blue),
    };
    return Semantics(
      container: true,
      child: Glass(
        radius: 20,
        child: Stack(
          children: [
            Positioned(
              left: 20,
              top: 16,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Center(child: LucideIcon(glyph, color: fg)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 64, right: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 42,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: LineText(notice.title, style: _title, baseline: 33)),
                        const SizedBox(width: 8),
                        LineText(time, style: AppText.caption, baseline: 33, color: AppColors.tertiary),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FText(notice.body, style: AppText.notice),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A flat message request aligned to the conversation text column. Its height follows
/// the preview, optional account badge and localized actions rather than clipping them.
class _RequestCard extends StatelessWidget {
  const _RequestCard({
    super.key,
    required this.request,
    required this.time,
    required this.image,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final ChatRequest request;
  final String time;
  final ImageProvider? image;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final user = request.user;
    final tier = request.rechargedTier;
    final pill = tier != null
        ? _RequestPill(
            label: l.chatListRecharged(NumberFormat.decimalPattern(locale).format(tier)),
            background: AppColors.coralTint,
            foreground: AppColors.coral,
            glyph: LucideGlyph.gem,
          )
        : request.newUser
        ? _RequestPill(label: l.chatListNewUser, background: AppColors.blueTint, foreground: AppColors.blue)
        : null;
    return Semantics(
      container: true,
      child: Stack(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 120),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _RowAvatar(key: ValueKey('request-avatar:${request.id}'), image: image, name: user.name, size: 64),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: FText(
                                user.name,
                                key: ValueKey('request-name:${request.id}'),
                                style: _rowName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 96),
                              child: FText(
                                time,
                                key: ValueKey('request-time:${request.id}'),
                                style: _rowTime,
                                color: AppColors.tertiary,
                                align: TextAlign.end,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        FText(
                          request.preview,
                          key: ValueKey('request-preview:${request.id}'),
                          style: _rowPreview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (pill != null) ...[
                          const SizedBox(height: 4),
                          Align(alignment: Alignment.centerLeft, child: pill),
                        ],
                        const SizedBox(height: 3),
                        Wrap(
                          spacing: 12,
                          children: [
                            _SmallButton(
                              key: ValueKey('request-accept:${request.id}'),
                              label: l.chatListAccept,
                              semanticsLabel: l.chatListAcceptLabel(user.name),
                              primary: true,
                              busy: busy,
                              onTap: busy ? null : onAccept,
                            ),
                            _SmallButton(
                              key: ValueKey('request-decline:${request.id}'),
                              label: l.chatListDecline,
                              semanticsLabel: l.chatListDeclineLabel(user.name),
                              primary: false,
                              busy: false,
                              onTap: busy ? null : onDecline,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 102,
            right: 24,
            bottom: 0,
            child: SizedBox(
              key: ValueKey('request-divider:${request.id}'),
              height: 0.5,
              child: const ColoredBox(color: AppColors.border),
            ),
          ),
        ],
      ),
    );
  }
}

/// A compact account badge. Long translations stay inside the request text column.
class _RequestPill extends StatelessWidget {
  const _RequestPill({required this.label, required this.background, required this.foreground, this.glyph});

  final String label;
  final Color background;
  final Color foreground;
  final LucideGlyph? glyph;

  static const _text = FStyle(size: 12, weight: FontWeight.w600, lineHeight: 18);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: _text.textStyle()),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = math.min(constraints.maxWidth, painter.width + 16 + (glyph != null ? 20 : 0));
      final height = math.max(24.0, painter.height + 6);
      painter.dispose();
      return Container(
        width: width,
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            if (glyph != null) ...[LucideIcon(glyph!, size: 14, color: foreground), const SizedBox(width: 6)],
            Flexible(
              child: FText(label, style: _text, color: foreground, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      );
    },
  );
}

const _smallButton = FStyle(size: 14, weight: FontWeight.w500, lineHeight: 20);

/// Accept and Decline use compact 34 px blue and red pills. Both keep a minimum
/// 48 px tap target and grow for localized labels and supported text scaling.
class _SmallButton extends StatelessWidget {
  const _SmallButton({
    super.key,
    required this.label,
    required this.semanticsLabel,
    required this.primary,
    required this.busy,
    required this.onTap,
  });

  final String label;
  final String semanticsLabel;
  final bool primary;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final painter = TextPainter(
        text: TextSpan(text: label, style: _smallButton.textStyle()),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      final width = math.min(constraints.maxWidth, math.max(104.0, painter.width + 24));
      final visualHeight = math.max(34.0, painter.height + 12);
      final tapHeight = math.max(48.0, visualHeight + 14);
      painter.dispose();
      return Tap(
        label: semanticsLabel,
        onTap: onTap,
        child: SizedBox(
          width: width,
          height: tapHeight,
          child: Center(
            child: Opacity(
              opacity: onTap == null && !busy ? 0.5 : 1,
              child: Container(
                key: ValueKey(primary ? 'request-accept-pill' : 'request-decline-pill'),
                width: width,
                height: visualHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: primary ? AppColors.blue : AppColors.error,
                  borderRadius: BorderRadius.circular(visualHeight / 2),
                ),
                child: busy
                    ? const DilkiSpinner(color: AppColors.white, radius: 7)
                    : FText(
                        label,
                        style: _smallButton,
                        color: AppColors.white,
                        align: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Loading mirrors the 80 px row rhythm, 52 px avatars and shared text inset.
class _SkeletonRows extends StatelessWidget {
  const _SkeletonRows();

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    physics: const NeverScrollableScrollPhysics(),
    child: Column(
      children: [
        for (var i = 0; i < 6; i++)
          const SizedBox(
            height: 80,
            child: Stack(
              children: [
                Positioned(left: 24, top: 14, child: Skeleton(width: 52, height: 52, radius: 26)),
                Positioned(left: 90, top: 18, child: Skeleton(width: 150, height: 12)),
                Positioned(left: 90, top: 44, child: Skeleton(width: 100, height: 10)),
                Positioned(right: 24, top: 20, child: Skeleton(width: 60, height: 14)),
              ],
            ),
          ),
      ],
    ),
  );
}
