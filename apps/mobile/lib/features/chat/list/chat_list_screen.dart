import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frndu_mobile/core/app_providers.dart';
import 'package:frndu_mobile/core/routing/navigation.dart';
import 'package:frndu_mobile/core/session/session_controller.dart';
import 'package:frndu_mobile/core/session/session_routes.dart';
import 'package:frndu_mobile/core/time.dart';
import 'package:frndu_mobile/features/chat/data/chat_models.dart';
import 'package:frndu_mobile/features/chat/list/chat_list_controller.dart';
import 'package:frndu_mobile/features/chat/list/chat_list_view.dart';
import 'package:frndu_mobile/features/shell/app_shell.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/l10n/app_localizations.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/dialogs/frndu_dialog.dart';
import 'package:frndu_mobile/shared/widgets/feedback/frndu_toast.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';

/// 27 Chat List, the Messages tab root of both bars. The host bar (with Requests) shows while
/// the account is a host; param `tab=requests` or `tab=notices` opens that tab. Param `peer`
/// (from 18 Incoming Call's Message) names a person, not a thread: once the list is in, their
/// conversation opens in 28 on top, or a toast says there is none (a host cannot start one).
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _scroll = ScrollController();
  late final bool _host = isApprovedHostOrNull(ref.read(sessionProvider));

  ChatListController get _ctrl => ref.read(chatListControllerProvider(_host).notifier);

  @override
  void initState() {
    super.initState();
    final tab = switch (widget.params['tab']) {
      'requests' when _host => ChatListTab.requests,
      'notices' => ChatListTab.notices,
      _ => null,
    };
    final peer = widget.params['peer']?.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (tab != null) unawaited(_ctrl.setTab(tab));
      if (peer != null && peer.isNotEmpty) _openPeer(peer);
    });
  }

  /// Opens the conversation with [peer] once the first page of conversations has answered.
  void _openPeer(String peer) {
    if (_tryOpenPeer(peer, ref.read(chatListControllerProvider(_host)))) return;
    late final ProviderSubscription<ChatListState> sub;
    sub = ref.listenManual(chatListControllerProvider(_host), (_, next) {
      if (_tryOpenPeer(peer, next)) sub.close();
    });
  }

  /// False while the conversations are still loading.
  bool _tryOpenPeer(String peer, ChatListState s) {
    final body = s.chats;
    if (body is PagedLoading<ChatSummary>) return false;
    if (!mounted) return true;
    final chat = body is PagedLoaded<ChatSummary> ? body.items.where((c) => c.peer.id == peer).firstOrNull : null;
    if (chat != null) {
      unawaited(_openChat(chat.id));
    } else {
      _toast(AppLocalizations.of(context).chatListNoConversation);
    }
    return true;
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  static ImageProvider? _image(String? url) => url == null ? null : NetworkImage(url);

  /// 28 on top; back on 27 the list is read again (unread count, preview, a mute or block in 28).
  Future<void> _openChat(String chatId) async {
    await context.pushScreen<void>('28', params: {'chat': chatId});
    if (mounted) unawaited(_ctrl.refresh());
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: FrnduToast(message: message, glyph: LucideGlyph.alertCircle),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  Future<void> _mute(ChatSummary chat) async {
    final l = AppLocalizations.of(context);
    if (!await _ctrl.toggleMute(chat) && mounted) _toast(l.chatListActionFailed);
  }

  Future<void> _delete(ChatSummary chat) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showFrnduDialog<bool>(
      context,
      builder: (ctx) => FrnduDialog(
        title: l.chatListDeleteTitle,
        body: l.chatListDeleteBody,
        actions: [
          FrnduButton(
            label: l.chatListDelete,
            kind: FrnduButtonKind.destructive,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
          FrnduButton(
            label: l.chatListCancel,
            kind: FrnduButtonKind.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) {
      _ctrl.openSwipe(null);
      return;
    }
    if (!await _ctrl.delete(chat) && mounted) _toast(l.chatListActionFailed);
  }

  Future<void> _accept(ChatRequest request) async {
    final l = AppLocalizations.of(context);
    final chatId = await _ctrl.accept(request);
    if (!mounted) return;
    if (chatId == null) {
      _toast(l.chatListActionFailed);
    } else {
      unawaited(_openChat(chatId));
    }
  }

  Future<void> _decline(ChatRequest request) async {
    final l = AppLocalizations.of(context);
    if (!await _ctrl.decline(request) && mounted) _toast(l.chatListActionFailed);
  }

  Future<void> _turnOn() async {
    final l = AppLocalizations.of(context);
    if (!await _ctrl.turnChatOn() && mounted) _toast(l.chatListTurnOnFailed);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(chatListControllerProvider(_host));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      // The search field needs a Material ancestor and the failure toasts a Scaffold; the bar
      // hides under the keyboard, so the page does not resize.
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: AppShell(
          tab: _host ? ShellTab.hostMessages : ShellTab.messages,
          child: ChatListView(
            state: s,
            deviceOnline: isOnline(ref),
            now: ref.read(clockProvider)(),
            image: _image,
            searchController: _search,
            searchFocus: _searchFocus,
            scrollController: _scroll,
            onQuery: _ctrl.setQuery,
            onTab: (tab) => unawaited(_ctrl.setTab(tab)),
            onChat: (chat) => unawaited(_openChat(chat.id)),
            onSwipe: _ctrl.openSwipe,
            onMute: (chat) => unawaited(_mute(chat)),
            onDelete: (chat) => unawaited(_delete(chat)),
            onAccept: (r) => unawaited(_accept(r)),
            onDecline: (r) => unawaited(_decline(r)),
            onTurnOn: () => unawaited(_turnOn()),
            onExplore: () => context.goScreen('13'),
            onRetry: () => unawaited(_ctrl.retry()),
            onRefresh: _ctrl.refresh,
            onNearEnd: () => unawaited(_ctrl.loadMore()),
          ),
        ),
      ),
    );
  }
}
