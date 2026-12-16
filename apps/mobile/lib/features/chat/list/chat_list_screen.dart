import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/session/session_controller.dart';
import 'package:dilki_mobile/core/session/session_routes.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/data/chat_models.dart';
import 'package:dilki_mobile/features/chat/data/chat_peer_photo.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_controller.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_view.dart';
import 'package:dilki_mobile/features/shell/app_shell.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
      'requests' => ChatListTab.requests,
      _ => null,
    };
    final peer = widget.params['peer']?.trim();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (tab != null) unawaited(_ctrl.setTab(tab));
      if (peer != null && peer.isNotEmpty) _openPeer(peer);
    });
  }

  /// Resolve the durable pair independently of inbox pagination or request acceptance.
  void _openPeer(String peer) {
    unawaited(() async {
      final account = ref.read(chatAccountProvider);
      try {
        final response = await ref
            .read(dioProvider)
            .get<Map<String, dynamic>>(
              '/chats/peer/${Uri.encodeComponent(peer)}',
              options: Options(extra: {'expectedAccountId': ?account}),
            );
        final id = response.data?['chat_id'];
        if (!mounted || ref.read(chatAccountProvider) != account) return;
        if (id is! String || id.isEmpty) throw const ContractFailure('invalid chat identity');
        await _openChat(id);
      } on Object {
        if (mounted && ref.read(chatAccountProvider) == account) {
          _toast(AppLocalizations.of(context).chatListNoConversation);
        }
      }
    }());
  }

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  ImageProvider? _image(String? url) => chatPeerPhotoImage(ref, url);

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
          content: DilkiToast(message: message, glyph: LucideGlyph.alertCircle),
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
    final account = ref.read(chatAccountProvider);
    final confirmed = await showDilkiDialog<bool>(
      context,
      builder: (ctx) => DilkiDialog(
        title: l.chatListDeleteTitle,
        body: l.chatListDeleteBody,
        actions: [
          DilkiButton(
            label: l.chatListDelete,
            kind: DilkiButtonKind.destructive,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
          DilkiButton(
            label: l.chatListCancel,
            kind: DilkiButtonKind.ghost,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
        ],
      ),
    );
    if (!mounted || ref.read(chatAccountProvider) != account) return;
    if (confirmed != true) {
      _ctrl.openSwipe(null);
      return;
    }
    final deletion = _ctrl.deleteWithUndo(chat);
    if (deletion == null) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l.chatListRemoved),
          duration: ChatDeletion.undoWindow,
          action: SnackBarAction(label: l.chatListUndo, onPressed: deletion.undo),
        ),
      );
    if (!await deletion.result && mounted && ref.read(chatAccountProvider) == account) _toast(l.chatListActionFailed);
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

  @override
  Widget build(BuildContext context) {
    ref.listen(chatAccountProvider, (previous, next) {
      if (previous != next) ScaffoldMessenger.maybeOf(context)?.removeCurrentSnackBar();
    });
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
            key: ValueKey(ref.watch(chatAccountProvider)),
            state: s,
            deviceOnline: isOnline(ref),
            now: ref.read(clockProvider)(),
            image: _image,
            searchController: _search,
            searchFocus: _searchFocus,
            scrollController: _scroll,
            showNotices: false,
            onQuery: _ctrl.setQuery,
            onTab: (tab) => unawaited(_ctrl.setTab(tab)),
            onChat: (chat) => unawaited(_openChat(chat.id)),
            onSwipe: _ctrl.openSwipe,
            onMute: (chat) => unawaited(_mute(chat)),
            onDelete: (chat) => unawaited(_delete(chat)),
            onAccept: (r) => unawaited(_accept(r)),
            onDecline: (r) => unawaited(_decline(r)),
            onTurnOn: () {},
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
