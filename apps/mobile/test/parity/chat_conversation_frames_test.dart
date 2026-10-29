import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/chat/conversation/conversation_controller.dart';
import 'package:frndu_mobile/features/chat/conversation/conversation_screen.dart';
import 'package:frndu_mobile/features/chat/conversation/conversation_view.dart';
import 'package:frndu_mobile/features/chat/conversation/conversation_widgets.dart';
import 'package:frndu_mobile/features/chat/conversation/data/conversation_models.dart';

import '../support/frame_harness.dart';

final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());
final _today = DateTime(2026, 10, 20);

const _peer = ChatPeer(id: 'H-1', name: 'Priya', online: true, photoUrl: 'priya.jpg');
const _rohan = ChatPeer(id: 'U-7', name: 'Rohan_K', online: true);

ChatMeta _meta({int used = 3, int balance = 120, ChatThreadState state = ChatThreadState.open, bool host = false}) =>
    ChatMeta(
      id: 'C-1',
      peer: host ? _rohan : _peer,
      viewerIsHost: host,
      state: state,
      muted: false,
      blockId: state == ChatThreadState.blocked ? 'B-1' : null,
      quota: host ? null : ChatQuota(freeLimit: 10, freeUsed: used, pricePerMessage: 3),
      balance: host ? null : balance,
    );

var _n = 0;
ChatMessage _m(String text, {bool me = false, MessageStatus status = MessageStatus.read}) {
  _n++;
  return ChatMessage(
    id: status == MessageStatus.sending || status == MessageStatus.failed ? null : 'M-$_n',
    clientMsgId: me ? 'c-$_n' : null,
    fromMe: me,
    text: text,
    createdAt: _today.add(Duration(hours: 9, minutes: _n)),
    status: status,
    masked: text.contains('XXXXXXXX'),
  );
}

List<ChatMessage> _thread({MessageStatus last = MessageStatus.delivered}) => [
  _m('Hi! Thanks for following me'),
  _m('Hey Priya, how are you?', me: true),
  _m('I am good! Just finished a long day.'),
  _m('What about you?'),
  _m('Pretty relaxed. Want to call later tonight?', me: true, status: last),
];

Widget _view(
  ConvState s, {
  bool online = true,
  ImageProvider? photo,
  TextEditingController? controller,
  FocusNode? focus,
  ScrollController? scroll,
}) => ConversationView(
  scrollController: scroll,
  state: s,
  online: online,
  today: _today,
  controller: controller ?? TextEditingController(),
  focusNode: focus ?? FocusNode(),
  photo: photo,
  onBack: () {},
  onProfile: () {},
  onVoiceCall: () {},
  onVideoCall: () {},
  onMore: () {},
  onSend: () {},
  onRetry: (_) {},
  onRecharge: () {},
  onUnblock: () {},
  onRetryLoad: () {},
  onNearTop: () {},
);

ConvReady _ready(List<ChatMessage> messages, {ChatMeta? meta, bool typing = false}) =>
    ConvReady(meta: meta ?? _meta(), messages: messages, nextCursor: null, peerTyping: typing);

Future<void> _frame(
  WidgetTester t,
  String frame,
  ConvState s, {
  bool online = true,
  Widget? overlay,
  Locale locale = const Locale('en'),
  List<Rect> extraMasks = const [],
}) async {
  final host = s is ConvReady && s.meta.viewerIsHost;
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          _view(s, online: online, photo: host ? null : _priya),
          if (overlay != null) ...[Positioned.fill(child: ColoredBox(color: AppColors.scrim)), overlay],
        ],
      ),
    ),
    locale: locale,
  );
  await expectParity(t, frame, masks: [..._bubbleMasks(t), ...extraMasks]);
}

/// Declared deviation (report, test/parity/README.md): the generator sizes each bubble and each
/// status line with its approximate width table (`tw()` in _gen/lib.py), the app with the real
/// glyphs. A received bubble's right end and a sent bubble (its left end, and its text, which
/// starts 16 px in) sit 1 to 8 px off sideways, as do the status icons. Masked: the right end of
/// received bubbles, sent bubbles from 12 px left of their left end, and the status icons.
/// Vertical layout, colors and every right-aligned edge are compared. Long-Message also breaks
/// the link differently (the generator splits it at a width estimate, Flutter after `/`), so the
/// text of its third line is masked there.
List<Rect> _bubbleMasks(WidgetTester t) {
  final out = <Rect>[];
  for (final e in find.byType(MessageBubble).evaluate()) {
    final bubble = find.descendant(of: find.byWidget(e.widget), matching: find.byType(Container)).first;
    final r = t.getRect(bubble);
    final mine = (e.widget as MessageBubble).message.fromMe;
    out.add(
      mine
          ? Rect.fromLTRB(r.left - 12, r.top - 1, r.right - 14, r.bottom + 1)
          // Devanagari runs measure up to 64 px narrower than tw() (Hindi, first bubble).
          : Rect.fromLTRB(r.right - 14, r.top - 1, r.right + 66, r.bottom + 1),
    );
  }
  for (final e in find.byType(StatusLine).evaluate()) {
    final r = t.getRect(find.byWidget(e.widget));
    out.add(Rect.fromLTWH(r.left - 12, r.top, 32, r.height));
  }
  final clip = t
      .renderObjectList<RenderClipRect>(find.byType(ClipRect))
      .map((c) {
        final o = c.localToGlobal(Offset.zero);
        return o & c.size;
      })
      .where((c) => c.top > 90 && c.height > 100);
  final viewport = clip.isEmpty ? Rect.largest : clip.first;
  return [for (final m in out) m.intersect(viewport)].where((m) => m.width > 0 && m.height > 0).toList();
}

Widget _sheet(Widget child) => Align(alignment: Alignment.bottomCenter, child: child);

void main() {
  setUp(() => _n = 0);

  group('28 Chat Conversation parity', () {
    testWidgets('28_Chat-Conversation_Default', (t) => _frame(t, '28_Chat-Conversation_Default', _ready(_thread())));

    testWidgets(
      '28_Chat-Conversation_Empty-Thread',
      (t) => _frame(t, '28_Chat-Conversation_Empty-Thread', _ready(const [], meta: _meta(used: 0))),
    );

    testWidgets('28_Chat-Conversation_Keyboard-Open', (t) async {
      final controller = TextEditingController(text: 'Sounds great, 9 pm?');
      final focus = FocusNode();
      final scroll = ScrollController();
      addTearDown(controller.dispose);
      addTearDown(focus.dispose);
      addTearDown(scroll.dispose);
      await pumpFrame(
        t,
        Scaffold(
          resizeToAvoidBottomInset: false,
          body: _view(_ready(_thread()), photo: _priya, controller: controller, focus: focus, scroll: scroll),
        ),
        keyboard: 291,
      );
      focus.requestFocus();
      await t.pump();
      // The frame shows the thread from its first message (scrolled up; the list opens on the newest).
      scroll.jumpTo(scroll.position.maxScrollExtent);
      await t.pump();
      // The frame draws an iOS keyboard; the OS draws its own.
      await expectParity(t, '28_Chat-Conversation_Keyboard-Open', masks: [keyboardMask, ..._bubbleMasks(t)]);
    });

    testWidgets(
      '28_Chat-Conversation_Sending',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Sending',
        _ready([
          ..._thread(),
          _m('Sounds great, 9 pm?', me: true, status: MessageStatus.sending),
        ], meta: _meta(used: 4)),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Read',
      (t) => _frame(t, '28_Chat-Conversation_Read', _ready(_thread(last: MessageStatus.read))),
    );

    testWidgets(
      '28_Chat-Conversation_Failed',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Failed',
        _ready([
          ..._thread(),
          _m('Want to call later tonight?', me: true, status: MessageStatus.failed),
        ], meta: _meta(used: 4)),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Typing-Indicator',
      (t) => _frame(t, '28_Chat-Conversation_Typing-Indicator', _ready(_thread(), typing: true)),
    );

    testWidgets(
      '28_Chat-Conversation_Long-Message',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Long-Message',
        extraMasks: const [Rect.fromLTWH(24, 247, 230, 46)],
        _ready([
          _m('Long words and links wrap inside the bubble: frndu.app/help/calls-and-billing'),
          _m(
            'And then a long message about my whole day, from the morning walk to the late dinner with my cousins.',
            me: true,
          ),
          _m('Wow, that is a long one!'),
        ]),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Contact-Masked',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Contact-Masked',
        _ready([
          _m('Hi! Thanks for following me'),
          _m('Hey Priya, how are you?', me: true),
          _m('My number is XXXXXXXX, message me there'),
        ]),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Quota-Used-Up',
      (t) => _frame(t, '28_Chat-Conversation_Quota-Used-Up', _ready(_thread(), meta: _meta(used: 10))),
    );

    testWidgets(
      '28_Chat-Conversation_Balance-Too-Low',
      (t) => _frame(t, '28_Chat-Conversation_Balance-Too-Low', _ready(_thread(), meta: _meta(used: 10, balance: 2))),
    );

    testWidgets(
      '28_Chat-Conversation_Request-Pending',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Request-Pending',
        _ready([
          _m('Hi Priya! Loved your intro.', me: true, status: MessageStatus.sent),
        ], meta: _meta(used: 1, state: ChatThreadState.requestPending)),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Host-Not-Accepting',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Host-Not-Accepting',
        _ready(_thread(), meta: _meta(state: ChatThreadState.hostNotAccepting)),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Overflow-Sheet',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Overflow-Sheet',
        _ready(_thread()),
        overlay: _sheet(ConversationOverflowSheet(hostView: false, onPick: (_) {})),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Mute-Sheet',
      (t) =>
          _frame(t, '28_Chat-Conversation_Mute-Sheet', _ready(_thread()), overlay: _sheet(MuteSheet(onPick: (_) {}))),
    );

    testWidgets(
      '28_Chat-Conversation_Block-Dialog',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Block-Dialog',
        _ready(_thread()),
        overlay: BlockDialog(name: 'Priya', hostView: false, onConfirm: () {}, onCancel: () {}),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Clear-Chat-Dialog',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Clear-Chat-Dialog',
        _ready(_thread()),
        overlay: ClearChatDialog(onConfirm: () {}, onCancel: () {}),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Blocked-User',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Blocked-User',
        _ready(_thread(), meta: _meta(state: ChatThreadState.blocked)),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Offline',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Offline',
        _ready([..._thread(), _m('Sounds great, 9 pm?', me: true, status: MessageStatus.sending)]),
        online: false,
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Hindi',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Hindi',
        _ready([_m('नमस्ते! आप कैसे हैं?'), _m('मैं ठीक हूँ, धन्यवाद!', me: true), _m('आज रात बात करें?')]),
      ),
    );

    testWidgets(
      '28_Chat-Conversation_Host-View',
      (t) => _frame(
        t,
        '28_Chat-Conversation_Host-View',
        _ready([
          _m('Thanks for the call! Talk tomorrow?'),
          _m('Sure, see you at 9!', me: true),
        ], meta: _meta(host: true)),
      ),
    );
  });
}
