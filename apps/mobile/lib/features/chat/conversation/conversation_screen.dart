import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/time.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_view.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_widgets.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_local_store.dart';
import 'package:dilki_mobile/features/chat/data/chat_peer_photo.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/feedback/dilki_toast.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// 28 Chat Conversation. Route params: `chat` (a thread, from 27) or `host` (from 16: the
/// host's thread, created by the first message). Without either (a stale or malformed link)
/// it shows that the chat is not available. Header: 16 (profile), 17 (voice and video call);
/// overflow: mute, 39 (report), block, clear; low balance: 30.
class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({super.key, required this.params});

  final Map<String, String> params;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> with WidgetsBindingObserver {
  /// Null when the route names no thread and no host.
  late final String? _chatId =
      _nonEmpty(widget.params['chat']) ??
      (_nonEmpty(widget.params['host']) == null ? null : 'host:${widget.params['host']}');
  final _text = TextEditingController();
  final _focus = FocusNode();
  bool _busy = false;
  bool _sending = false;
  Timer? _draftTimer;
  bool _restoredDraft = false;
  bool _settingDraft = false;
  bool _draftDirty = false;
  bool _backing = false;
  ChatLocalStore? _draftStore;
  String? _draftAccount;
  String? _draftThread;
  int _draftGeneration = 0;
  Completer<bool>? _enqueue;
  String? _enqueueText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _text.addListener(_changed);
  }

  void _changed() {
    if (_settingDraft || _chatId == null) return;
    _draftDirty = true;
    _ctrl.typing(_text.text.trim().isNotEmpty);
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) unawaited(_saveDraft().catchError((Object _) {}));
    });
  }

  /// Capture the original account/store before awaiting platform storage or route disposal.
  Future<void> _saveDraft() async {
    final store = _draftStore, account = _draftAccount, thread = _draftThread;
    if (!_draftDirty || store == null || account == null || thread == null) return;
    final text = _text.text;
    final enqueue = _enqueue;
    if (enqueue != null && text == _enqueueText && await enqueue.future) return;
    await store.saveDraft(account, thread, text);
    if (mounted && identical(store, _draftStore) && account == _draftAccount && _text.text == text) {
      _draftDirty = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_chatId != null) {
      _ctrl.setVisible(state == AppLifecycleState.resumed && (ModalRoute.of(context)?.isCurrent ?? false));
    }
    if (state == AppLifecycleState.resumed && _chatId != null) unawaited(_ctrl.refresh());
  }

  static String? _nonEmpty(String? v) => v == null || v.trim().isEmpty ? null : v;

  // Only used while a thread is on screen, so [_chatId] is set.
  ConversationController get _ctrl => ref.read(conversationControllerProvider(_chatId!).notifier);

  ConvReady? get _ready => switch (ref.read(conversationControllerProvider(_chatId!))) {
    final ConvReady r => r,
    _ => null,
  };

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draftTimer?.cancel();
    // External navigation and system Back also preserve edits inside the debounce window.
    unawaited(_saveDraft().catchError((Object _) {}));
    _text.removeListener(_changed);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _toast(String message, LucideGlyph glyph) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: DilkiToast(message: message, glyph: glyph),
          backgroundColor: Colors.transparent,
          elevation: 0,
          behavior: SnackBarBehavior.floating,
          padding: EdgeInsets.zero,
        ),
      );
  }

  void _back() {
    if (_backing) return;
    _backing = true;
    _draftTimer?.cancel();
    unawaited(() async {
      try {
        await _saveDraft();
        if (!mounted) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.goScreen('27');
        }
      } on Object {
        if (mounted) _toast(AppLocalizations.of(context).chatConvActionFailed, LucideGlyph.alertCircle);
      } finally {
        _backing = false;
      }
    }());
  }

  void _send() {
    final text = _text.text;
    if (_sending || text.trim().isEmpty) return;
    _sending = true;
    _draftTimer?.cancel();
    final enqueue = Completer<bool>();
    _enqueue = enqueue;
    _enqueueText = text;
    final generation = _draftGeneration;
    unawaited(() async {
      try {
        await _ctrl.send(
          text,
          onQueued: () {
            if (!enqueue.isCompleted) enqueue.complete(true);
            if (!mounted || generation != _draftGeneration || _text.text != text) return;
            _draftDirty = false;
            _settingDraft = true;
            _text.clear();
            _settingDraft = false;
          },
        );
      } on Object {
        if (mounted) _toast(AppLocalizations.of(context).chatConvActionFailed, LucideGlyph.alertCircle);
      } finally {
        if (!enqueue.isCompleted) enqueue.complete(false);
        if (identical(_enqueue, enqueue)) {
          _enqueue = null;
          _enqueueText = null;
        }
        _sending = false;
      }
    }());
  }

  void _call(String mode) {
    final peer = _ready?.meta.peer;
    if (peer != null) unawaited(context.pushScreen<void>('17', params: {'host': peer.id, 'mode': mode}));
  }

  void _profile() {
    final r = _ready;
    // Hosts open the user's details from 27; the host profile (16) is for users.
    if (r == null || r.meta.viewerIsHost) return;
    unawaited(context.pushScreen<void>('16', params: {'id': r.meta.peer.id}));
  }

  Future<void> _recharge() async {
    await context.pushScreen<void>('30', params: const {'from': '28'});
    if (mounted) await _ctrl.refresh();
  }

  /// Runs a thread action once at a time; a failure shows a toast.
  Future<void> _act(Future<void> Function() run, {String? done, LucideGlyph doneGlyph = LucideGlyph.bellOff}) async {
    if (_busy) return;
    _busy = true;
    final l = AppLocalizations.of(context);
    try {
      await run();
      if (mounted && done != null) _toast(done, doneGlyph);
    } on Object catch (_) {
      if (mounted) _toast(l.chatConvActionFailed, LucideGlyph.alertCircle);
    } finally {
      _busy = false;
    }
  }

  Future<void> _more() async {
    final r = _ready;
    if (r == null) return;
    _focus.unfocus();
    final l = AppLocalizations.of(context);
    final picked = await showDilkiSheet<ChatOverflowAction>(
      context,
      builder: (sheet) => ConversationOverflowSheet(
        hostView: r.meta.viewerIsHost,
        muted: r.meta.muted,
        onPick: (a) => Navigator.of(sheet).pop(a),
      ),
    );
    if (!mounted || picked == null) return;
    switch (picked) {
      case ChatOverflowAction.profile:
        _profile();
      case ChatOverflowAction.mute:
        final duration = await showDilkiSheet<MuteDuration>(
          context,
          builder: (sheet) => MuteSheet(onPick: (d) => Navigator.of(sheet).pop(d)),
        );
        if (mounted && duration != null) await _act(() => _ctrl.mute(duration), done: l.chatConvMuted);
      case ChatOverflowAction.unmute:
        await _act(() => _ctrl.mute(MuteDuration.off), done: l.chatConvUnmuted, doneGlyph: LucideGlyph.bell);
      case ChatOverflowAction.report:
        unawaited(context.pushScreen<void>('39', params: {'host': r.meta.peer.id, 'chat': r.meta.id}));
      case ChatOverflowAction.block:
        final ok = await showDilkiDialog<bool>(
          context,
          builder: (d) => BlockDialog(
            name: r.meta.peer.name,
            hostView: r.meta.viewerIsHost,
            onConfirm: () => Navigator.of(d).pop(true),
            onCancel: () => Navigator.of(d).pop(false),
          ),
        );
        if (mounted && ok == true) await _act(_ctrl.block);
      case ChatOverflowAction.clear:
        final ok = await showDilkiDialog<bool>(
          context,
          builder: (d) =>
              ClearChatDialog(onConfirm: () => Navigator.of(d).pop(true), onCancel: () => Navigator.of(d).pop(false)),
        );
        if (mounted && ok == true) await _act(_ctrl.clear);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(chatAccountProvider, (previous, next) {
      if (previous == next) return;
      _draftTimer?.cancel();
      _draftStore = null;
      _draftAccount = null;
      _draftThread = null;
      _draftDirty = false;
      ++_draftGeneration;
      _restoredDraft = false;
      _settingDraft = true;
      _text.clear();
      _settingDraft = false;
    });
    final chatId = _chatId;
    if (chatId == null) {
      final l = AppLocalizations.of(context);
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: DilkiBackground(
            child: CenterState(
              glyph: LucideGlyph.messageCircle,
              title: l.chatConvMissingTitle,
              body: l.chatConvMissingBody,
              actions: [DilkiButton(label: l.chatConvGoBack, onPressed: _back)],
            ),
          ),
        ),
      );
    }
    final state = ref.watch(conversationControllerProvider(chatId));
    final account = ref.watch(chatAccountProvider);
    final store = ref.watch(chatLocalStoreProvider);
    if (state is ConvReady && account != null) {
      _draftStore = store;
      _draftAccount = account;
      _draftThread = state.meta.id;
    }
    final visible =
        (ModalRoute.isCurrentOf(context) ?? false) &&
        !{
          AppLifecycleState.inactive,
          AppLifecycleState.paused,
          AppLifecycleState.hidden,
          AppLifecycleState.detached,
        }.contains(WidgetsBinding.instance.lifecycleState);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _ctrl.setVisible(visible);
      if (state is ConvReady && !_restoredDraft) {
        _restoredDraft = true;
        final draftGeneration = _draftGeneration;
        unawaited(() async {
          try {
            final draft = await _ctrl.draft();
            if (mounted &&
                draftGeneration == _draftGeneration &&
                !_draftDirty &&
                _enqueue == null &&
                _text.text.isEmpty &&
                draft != null) {
              _settingDraft = true;
              _text.text = draft;
              _settingDraft = false;
            }
          } on Object {
            /* Leave composition usable if secure storage is unavailable. */
          }
        }());
      }
    });
    final photoUrl = state is ConvReady ? state.meta.peer.photoUrl : null;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: ConversationView(
          state: state,
          online: isOnline(ref),
          today: ref.watch(clockProvider)().toLocal(),
          controller: _text,
          focusNode: _focus,
          photo: chatPeerPhotoImage(ref, photoUrl),
          onBack: _back,
          onProfile: _profile,
          onVoiceCall: () => _call('voice'),
          onVideoCall: () => _call('video'),
          onMore: () => unawaited(_more()),
          onSend: _send,
          onRetry: (m) => unawaited(_ctrl.retry(m)),
          onRecharge: () => unawaited(_recharge()),
          onUnblock: () => unawaited(_act(_ctrl.unblock)),
          onRetryLoad: () => unawaited(_ctrl.retryLoad()),
          onNearTop: () => unawaited(_ctrl.loadOlder()),
        ),
      ),
    );
  }
}

/// What the overflow sheet picked.
enum ChatOverflowAction { profile, mute, unmute, report, block, clear }

/// The overflow sheet: View profile (users), Mute (Unmute while muted), Report, Block, Clear chat.
class ConversationOverflowSheet extends StatelessWidget {
  const ConversationOverflowSheet({super.key, required this.hostView, required this.onPick, this.muted = false});

  final bool hostView;

  /// The thread is muted: the row lifts it instead.
  final bool muted;
  final ValueChanged<ChatOverflowAction> onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChatSheet(
      rows: [
        if (!hostView)
          ChatSheetRow(
            label: l.chatConvViewProfile,
            glyph: LucideGlyph.user,
            onTap: () => onPick(ChatOverflowAction.profile),
          ),
        if (muted)
          ChatSheetRow(label: l.chatConvUnmute, glyph: LucideGlyph.bell, onTap: () => onPick(ChatOverflowAction.unmute))
        else
          ChatSheetRow(label: l.chatConvMute, glyph: LucideGlyph.bellOff, onTap: () => onPick(ChatOverflowAction.mute)),
        ChatSheetRow(label: l.chatConvReport, glyph: LucideGlyph.flag, onTap: () => onPick(ChatOverflowAction.report)),
        ChatSheetRow(
          label: l.chatConvBlock,
          glyph: LucideGlyph.userX,
          color: AppColors.error,
          onTap: () => onPick(ChatOverflowAction.block),
        ),
        ChatSheetRow(
          label: l.chatConvClear,
          glyph: LucideGlyph.trash2,
          color: AppColors.error,
          onTap: () => onPick(ChatOverflowAction.clear),
        ),
      ],
    );
  }
}

/// The mute sheet: 1 hour, 8 hours, 1 week, Always.
class MuteSheet extends StatelessWidget {
  const MuteSheet({super.key, required this.onPick});

  final ValueChanged<MuteDuration> onPick;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ChatSheet(
      title: l.chatConvMuteTitle,
      rows: [
        for (final (d, label) in [
          (MuteDuration.hour, l.chatConvMuteHour),
          (MuteDuration.eightHours, l.chatConvMuteEightHours),
          (MuteDuration.week, l.chatConvMuteWeek),
          (MuteDuration.always, l.chatConvMuteAlways),
        ])
          ChatSheetRow(label: label, glyph: LucideGlyph.bellOff, onTap: () => onPick(d)),
      ],
    );
  }
}

class BlockDialog extends StatelessWidget {
  const BlockDialog({
    super.key,
    required this.name,
    required this.hostView,
    required this.onConfirm,
    required this.onCancel,
  });

  final String name;
  final bool hostView;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiDialog(
      icon: LucideGlyph.userX,
      iconColor: AppColors.error,
      iconBackground: AppColors.coralTint,
      title: l.chatConvBlockTitle(name),
      body: hostView ? l.chatConvBlockBodyHost : l.chatConvBlockBody,
      actions: [
        DilkiButton(label: l.chatConvBlock, kind: DilkiButtonKind.destructive, onPressed: onConfirm),
        DilkiButton(label: l.chatConvCancel, kind: DilkiButtonKind.ghost, onPressed: onCancel),
      ],
    );
  }
}

class ClearChatDialog extends StatelessWidget {
  const ClearChatDialog({super.key, required this.onConfirm, required this.onCancel});

  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return DilkiDialog(
      icon: LucideGlyph.trash2,
      iconColor: AppColors.error,
      iconBackground: AppColors.coralTint,
      title: l.chatConvClearTitle,
      body: l.chatConvClearBody,
      actions: [
        DilkiButton(label: l.chatConvClear, kind: DilkiButtonKind.destructive, onPressed: onConfirm),
        DilkiButton(label: l.chatConvCancel, kind: DilkiButtonKind.ghost, onPressed: onCancel),
      ],
    );
  }
}
