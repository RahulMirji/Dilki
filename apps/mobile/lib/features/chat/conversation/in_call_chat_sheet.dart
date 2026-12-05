import 'dart:async';

import 'package:dilki_mobile/core/app_providers.dart';
import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/routing/navigation.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/features/calls/in_call/in_call_sheets.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_widgets.dart';
import 'package:dilki_mobile/features/chat/conversation/data/conversation_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_repository.dart';
import 'package:dilki_mobile/features/chat/data/chat_session.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The same persistent conversation as Messages, displayed above a running call.
/// Joining a call never accepts a pending chat request on the host's behalf.
class InCallChatSheet extends ConsumerStatefulWidget {
  const InCallChatSheet({super.key, required this.peerId, required this.name, required this.viewerIsHost});

  final String peerId;
  final String name;
  final bool viewerIsHost;

  @override
  ConsumerState<InCallChatSheet> createState() => _InCallChatSheetState();
}

class _InCallChatSheetState extends ConsumerState<InCallChatSheet> with WidgetsBindingObserver {
  final _text = TextEditingController();
  final _focus = FocusNode();
  String? _thread;
  ConversationController? _controller;
  Timer? _draftTimer;
  bool _resolving = true;
  bool _missing = false;
  bool _actionFailed = false;
  bool _sending = false;
  bool _accepting = false;
  bool _restoringDraft = false;
  bool _draftRequested = false;
  bool _edited = false;
  bool _visible = false;
  bool _readable = false;
  int _resolution = 0;
  Completer<bool>? _enqueue;
  String? _enqueueText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _text.addListener(_changed);
    unawaited(_resolve());
  }

  Future<void> _resolve() async {
    final revision = ++_resolution;
    if (mounted) {
      setState(() {
        _resolving = true;
        _missing = false;
      });
    }
    try {
      final account = ref.read(chatAccountProvider);
      if (!widget.viewerIsHost) {
        final repository = ref.read(conversationRepositoryProvider);
        if (repository is! ChatLifecycleRepository) throw const ContractFailure('chat lifecycle unavailable');
        final id = await (repository as ChatLifecycleRepository).openHost(widget.peerId);
        if (!mounted || revision != _resolution || ref.read(chatAccountProvider) != account) return;
        setState(() {
          _thread = id;
          _resolving = false;
        });
        return;
      }
      final response = await ref
          .read(dioProvider)
          .get<Object?>(
            '/chats/peer/${Uri.encodeComponent(widget.peerId)}',
            options: Options(extra: {'expectedAccountId': ?account}),
          );
      final body = response.data;
      if (body is! Map || body['chat_id'] is! String || (body['chat_id'] as String).isEmpty) {
        throw const ContractFailure('"chat_id" must be a nonempty string');
      }
      if (!mounted || revision != _resolution || ref.read(chatAccountProvider) != account) return;
      setState(() {
        _thread = body['chat_id'] as String;
        _resolving = false;
      });
    } on Object catch (error) {
      if (!mounted || revision != _resolution) return;
      final failure = AppFailure.from(error);
      setState(() {
        _resolving = false;
        _missing = failure is ApiFailure && failure.status == 404;
      });
    }
  }

  void _changed() {
    if (_restoringDraft) return;
    _edited = true;
    _controller?.typing(_text.text.trim().isNotEmpty);
    _draftTimer?.cancel();
    _draftTimer = Timer(const Duration(milliseconds: 350), () => unawaited(_saveDraft()));
  }

  Future<void> _saveDraft() async {
    final controller = _controller;
    if (controller == null) return;
    final text = _text.text;
    final enqueue = _enqueue;
    try {
      if (enqueue != null && text == _enqueueText && await enqueue.future) return;
      await controller.saveDraft(text);
    } on Object {
      if (mounted) setState(() => _actionFailed = true);
    }
  }

  Future<void> _restoreDraft(ConversationController controller) async {
    try {
      final draft = await controller.draft();
      if (!mounted || _edited || _text.text.isNotEmpty || draft == null) return;
      _restoringDraft = true;
      _text.text = draft;
      _restoringDraft = false;
    } on Object {
      if (mounted) setState(() => _actionFailed = true);
    }
  }

  bool get _resumed =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _syncVisible() {
    final visible = mounted && _readable && _resumed && ModalRoute.of(context)?.isCurrent == true;
    if (visible == _visible) return;
    _visible = visible;
    _controller?.setVisible(visible);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _syncVisible();

  Future<void> _send() async {
    final controller = _controller;
    final text = _text.text;
    if (controller == null || _sending || text.trim().isEmpty || text.runes.length > 2000) return;
    setState(() {
      _sending = true;
      _actionFailed = false;
    });
    _draftTimer?.cancel();
    final enqueue = Completer<bool>();
    _enqueue = enqueue;
    _enqueueText = text;
    try {
      final accepted = await controller.send(
        text,
        onQueued: () {
          if (!enqueue.isCompleted) enqueue.complete(true);
          if (!mounted || _text.text != text) return;
          _edited = false;
          _restoringDraft = true;
          _text.clear();
          _restoringDraft = false;
        },
      );
      if (!mounted) return;
      if (!accepted) {
        setState(() => _actionFailed = true);
      }
    } on Object {
      // Storage must accept the outbox entry before the input can be cleared.
      if (mounted) setState(() => _actionFailed = true);
    } finally {
      if (!enqueue.isCompleted) enqueue.complete(false);
      if (identical(_enqueue, enqueue)) {
        _enqueue = null;
        _enqueueText = null;
      }
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _accept(String thread) async {
    if (_accepting) return;
    setState(() {
      _accepting = true;
      _actionFailed = false;
    });
    try {
      await ref.read(chatRepositoryProvider).accept(thread);
      if (mounted) await _controller?.refresh();
    } on Object {
      if (mounted) setState(() => _actionFailed = true);
    } finally {
      if (mounted) setState(() => _accepting = false);
    }
  }

  Future<void> _retry(ChatMessage message) async {
    try {
      await _controller?.retry(message);
    } on Object {
      if (mounted) setState(() => _actionFailed = true);
    }
  }

  void _messages() {
    _controller?.setVisible(false);
    final routerContext = Navigator.of(context).context;
    Navigator.of(context).pop();
    unawaited(routerContext.pushScreen<void>('27', params: {'peer': widget.peerId}));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _draftTimer?.cancel();
    _controller?.setVisible(false);
    final controller = _controller;
    if (controller != null && _edited) unawaited(_saveDraft());
    _text.removeListener(_changed);
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final thread = _thread;
    final state = thread == null ? null : ref.watch(conversationControllerProvider(thread));
    final ready = state is ConvReady ? state : null;
    _readable = ready != null;
    if (thread != null) {
      final controller = ref.read(conversationControllerProvider(thread).notifier);
      if (!identical(_controller, controller)) _visible = false;
      _controller = controller;
      if (ready != null && !_draftRequested) {
        _draftRequested = true;
        unawaited(_restoreDraft(_controller!));
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncVisible();
      });
    }
    final online = ref.watch(onlineProvider).value ?? true;
    final canSend = ready?.canSend == true && !_sending;
    final screen = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final usable = (screen.height - keyboard - MediaQuery.viewPaddingOf(context).top - 12).clamp(0.0, double.infinity);
    final height = InCallChatDrawer.heightOf(context).clamp(0.0, usable);
    final panel = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: FText(
                  l.inCallChatWith(widget.name),
                  style: AppText.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TopBarButton(
                glyph: LucideGlyph.x,
                onTap: () => Navigator.of(context).pop(),
                semanticLabel: l.inCallClose,
                look: TopBarButtonLook.bare,
              ),
            ],
          ),
        ),
        Expanded(child: _body(l, state, ready, online)),
        if (ready?.meta.balanceTooLow == true)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
            child: DilkiButton(
              label: l.lowBalanceAdd,
              onPressed: () async {
                await context.pushScreen<void>('30', params: const {'from': 'in_call_chat'});
                if (mounted && _controller != null) unawaited(_controller!.refresh());
              },
            ),
          ),
        if (_actionFailed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
            child: FText(l.chatConvActionFailed, style: AppText.notice, color: AppColors.error),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(16, 8, 16, keyboard > 0 ? 12 : MediaQuery.paddingOf(context).bottom + 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _focus,
                  enabled: canSend,
                  minLines: 1,
                  maxLines: height < 360 ? 1 : 3,
                  inputFormatters: [_CodepointLimit(2000)],
                  textInputAction: TextInputAction.send,
                  onSubmitted: canSend ? (_) => unawaited(_send()) : null,
                  decoration: InputDecoration(
                    hintText: l.inCallTypeMessage,
                    filled: true,
                    fillColor: AppColors.creamSurface,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _text,
                builder: (_, value, _) => IconButton(
                  tooltip: l.inCallSend,
                  onPressed: canSend && value.text.trim().isNotEmpty ? () => unawaited(_send()) : null,
                  icon: const LucideIcon(LucideGlyph.send, color: AppColors.blue),
                ),
              ),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SizedBox(
        height: height,
        child: DilkiSheet(
          child: height < 240 ? SingleChildScrollView(child: SizedBox(height: 240, child: panel)) : panel,
        ),
      ),
    );
  }

  Widget _body(AppLocalizations l, ConvState? state, ConvReady? ready, bool online) {
    if (_resolving || state is ConvLoading) {
      return Center(
        child: Semantics(
          label: l.chatConvLoading,
          child: const DilkiSpinner(color: AppColors.blue),
        ),
      );
    }
    if (ready == null) {
      return SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FText(_missing ? l.chatConvMissingTitle : l.chatConvErrorTitle, style: AppText.bodyMedium),
              const SizedBox(height: 8),
              FText(_missing ? l.chatListNoConversation : l.chatConvErrorBody, style: AppText.body),
              const SizedBox(height: 12),
              if (!_missing)
                DilkiButton(
                  label: l.chatConvRetry,
                  onPressed: () => unawaited(_thread == null ? _resolve() : _controller!.retryLoad()),
                ),
              DilkiButton(label: l.chatListTitle, kind: DilkiButtonKind.ghost, onPressed: _messages),
            ],
          ),
        ),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 60 && ready.nextCursor != null && !ready.loadingOlder) {
          unawaited(_controller?.loadOlder());
        }
        return false;
      },
      child: ListView(
        reverse: true,
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (ready.peerTyping) TypingBubble(label: l.chatConvTyping(widget.name)),
          for (final message in ready.messages.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MessageBubble(message: message, onRetry: ready.canSend ? () => unawaited(_retry(message)) : null),
            ),
          if (ready.meta.state == ChatThreadState.requestPending)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: widget.viewerIsHost
                  ? DilkiButton(
                      label: l.chatListAccept,
                      loading: _accepting,
                      onPressed: _accepting ? null : () => unawaited(_accept(ready.meta.id)),
                    )
                  : FText(l.chatConvPendingNote(widget.name), style: AppText.notice),
            ),
          if (ready.meta.state == ChatThreadState.blocked || ready.meta.state == ChatThreadState.hostNotAccepting)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: FText(
                ready.meta.state == ChatThreadState.blocked ? l.chatConvBlockedNote : l.chatConvHostNotAccepting,
                style: AppText.notice,
              ),
            ),
          if (ready.meta.freeTest)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: FText(l.chatFreeTest, style: AppText.notice),
            ),
          if (!online)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: FText(l.chatOfflineDelivery, style: AppText.notice),
            ),
          if (ready.loadingOlder) const Center(child: DilkiSpinner(color: AppColors.blue)),
        ],
      ),
    );
  }
}

class _CodepointLimit extends TextInputFormatter {
  _CodepointLimit(this.maximum);
  final int maximum;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) =>
      newValue.text.runes.length <= maximum ? newValue : oldValue;
}
