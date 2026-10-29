@Tags(['parity'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/features/chat/data/chat_models.dart';
import 'package:frndu_mobile/features/chat/list/chat_list_controller.dart';
import 'package:frndu_mobile/features/chat/list/chat_list_view.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';

import '../support/frame_harness.dart';

// 27 Chat List (14 frames), filled with the frames' sample conversations. The tab bar belongs to
// the shell (00) and is compared too (the frames draw the Messages badge 3).

final _photos = <String, ImageProvider>{};
ImageProvider? _photo(String? url) {
  if (url == null) return null;
  final name = Uri.parse(url).pathSegments.last;
  final file = File('test/fixtures/home/$name');
  if (!file.existsSync()) return null;
  return _photos.putIfAbsent(url, () => MemoryImage(file.readAsBytesSync()));
}

final _now = DateTime(2026, 10, 28, 9, 41); // A Wednesday, as the frames' "Mon" and "Sun".
DateTime _at(int daysAgo, int h, int m) => DateTime(_now.year, _now.month, _now.day - daysAgo, h, m);

ChatSummary _chat(
  String id,
  String name,
  String? photo,
  DateTime at,
  String text, {
  int unread = 0,
  bool typing = false,
  bool verified = true,
}) => ChatSummary(
  id: id,
  peer: ChatPeer(
    id: 'p_$id',
    name: name,
    photoUrl: photo == null ? null : 'https://cdn.test/$photo',
    verified: verified,
  ),
  lastMessage: ChatPreview(text: text, at: at),
  unreadCount: unread,
  typing: typing,
  muted: false,
);

List<ChatSummary> _userChats({String first = 'Priya'}) => [
  _chat('c1', first, 'priya.jpg', _at(0, 9, 41), 'See you tonight at 9?', unread: 2),
  _chat('c2', 'Ananya', 'ananya.jpg', _at(0, 8, 15), 'That was such a fun call, thanks!'),
  _chat('c3', 'Meera', 'priya_full.jpg', _at(1, 21, 0), 'Hi', typing: true),
  _chat('c4', 'Sana', 'ananya_alt.jpg', _at(2, 18, 0), 'Haha yes, Kannada movies are the best', unread: 1),
  _chat('c5', 'Kavya', 'ananya.jpg', _at(2, 11, 0), 'Good night'),
  _chat('c6', 'Riya', 'priya_alt.jpg', _at(3, 20, 0), 'Okay, talk soon'),
];

final _hostChats = [
  _chat('h1', 'Rohan_K', null, _at(0, 9, 52), 'Thanks for the call! Talk tomorrow?', unread: 1, verified: false),
  _chat('h2', 'Vikram', null, _at(0, 9, 10), 'Haha, that was fun', verified: false),
  _chat('h3', 'Arjun.S', null, _at(1, 22, 0), 'Good night', verified: false),
  _chat('h4', 'Kabir_07', null, _at(2, 19, 0), 'See you soon', verified: false),
];

ChatRequest _request(String id, String name, DateTime at, String preview, {int? tier, bool newUser = false}) =>
    ChatRequest(
      id: id,
      user: ChatPeer(id: 'u_$id', name: name, photoUrl: null, verified: false),
      rechargedTier: tier,
      newUser: newUser,
      preview: preview,
      createdAt: at,
    );

final _requests = ChatRequests(
  items: [
    _request('r1', 'Rohan_K', _at(0, 10, 2), 'Hi Priya, can we talk about XXXXXXXX…', tier: 5000),
    _request('r2', 'Vikram', _at(0, 9, 20), 'Hello! Loved your intro audio.', tier: 1000),
    _request('r3', 'Arjun.S', _at(1, 18, 0), 'Hey, are you free for a call?', newUser: true),
  ],
  expiryDays: 7,
);

const _noRequests = ChatRequests(items: [], expiryDays: 7);

final _userNotices = [
  SystemNotice(
    id: 'n1',
    kind: NoticeKind.recharge,
    title: 'Recharge successful',
    body: '+550 diamonds were added to your wallet, including a 50 bonus.',
    createdAt: _at(0, 9, 0),
  ),
  SystemNotice(
    id: 'n2',
    kind: NoticeKind.safety,
    title: 'Safety reminder',
    body: 'Never share your phone number, OTPs or money with anyone on Frndu.',
    createdAt: _at(2, 12, 0),
  ),
];

ChatListState _state({
  bool host = false,
  ChatListTab tab = ChatListTab.chats,
  String query = '',
  PagedBody<ChatSummary>? chats,
  PagedBody<SystemNotice>? notices,
  ChatRequests? requests,
  bool chatOff = false,
  String? openSwipe,
}) => ChatListState(
  host: host,
  tab: tab,
  query: query,
  chats: chats ?? PagedLoaded(items: host ? _hostChats : _userChats(), nextCursor: null),
  notices: notices ?? PagedLoaded(items: _userNotices, nextCursor: null),
  requests: host ? RequestsLoaded(requests ?? _requests) : null,
  chatOff: chatOff,
  openSwipe: openSwipe,
);

void _noop() {}

Future<void> _frame(WidgetTester t, String frame, ChatListState s, {bool online = true}) async {
  final search = TextEditingController(text: s.query);
  final focus = FocusNode();
  addTearDown(search.dispose);
  addTearDown(focus.dispose);
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: AppShellView(
        tab: s.host ? ShellTab.hostMessages : ShellTab.messages,
        unreadChats: 3,
        onTab: (_) {},
        child: ChatListView(
          state: s,
          deviceOnline: online,
          now: _now,
          image: _photo,
          searchController: search,
          searchFocus: focus,
          onQuery: (_) {},
          onTab: (_) {},
          onChat: (_) {},
          onSwipe: (_) {},
          onMute: (_) {},
          onDelete: (_) {},
          onAccept: (_) {},
          onDecline: (_) {},
          onTurnOn: _noop,
          onExplore: _noop,
          onRetry: _noop,
          onRefresh: () async {},
          onNearEnd: _noop,
        ),
      ),
    ),
  );
  if (s.query.isNotEmpty) {
    // The frames draw the focused field with its caret, without a keyboard.
    focus.requestFocus();
    await t.pump();
  }
  await expectParity(t, frame);
}

void main() {
  group('27 Chat List', () {
    testWidgets('Loading', (t) => _frame(t, '27_Chat-List_Loading', _state(chats: const PagedLoading())));
    testWidgets('Chats', (t) => _frame(t, '27_Chat-List_Chats', _state()));
    testWidgets('Chats-Swipe-Actions', (t) => _frame(t, '27_Chat-List_Chats-Swipe-Actions', _state(openSwipe: 'c2')));
    testWidgets(
      'Chats-Empty',
      (t) => _frame(t, '27_Chat-List_Chats-Empty', _state(chats: const PagedLoaded(items: [], nextCursor: null))),
    );
    testWidgets('System-Notices', (t) => _frame(t, '27_Chat-List_System-Notices', _state(tab: ChatListTab.notices)));
    testWidgets(
      'Notices-Empty',
      (t) => _frame(
        t,
        '27_Chat-List_Notices-Empty',
        _state(
          tab: ChatListTab.notices,
          notices: const PagedLoaded(items: [], nextCursor: null),
        ),
      ),
    );
    testWidgets(
      'Search-Results',
      (t) => _frame(
        t,
        '27_Chat-List_Search-Results',
        _state(
          query: 'Pri',
          chats: PagedLoaded(items: [_userChats().first], nextCursor: null),
        ),
      ),
    );
    testWidgets(
      'Search-No-Results',
      (t) => _frame(
        t,
        '27_Chat-List_Search-No-Results',
        _state(
          query: 'Zxq',
          chats: const PagedLoaded(items: [], nextCursor: null),
        ),
      ),
    );
    testWidgets(
      'Long-Name',
      (t) => _frame(
        t,
        '27_Chat-List_Long-Name',
        _state(
          chats: PagedLoaded(items: _userChats(first: 'Priyanka Venkataraman'), nextCursor: null),
        ),
      ),
    );
    testWidgets(
      'Offline',
      (t) => _frame(
        t,
        '27_Chat-List_Offline',
        _state(chats: PagedLoaded(items: _userChats(), nextCursor: null, cached: true)),
        online: false,
      ),
    );
    testWidgets('Host-Chats', (t) => _frame(t, '27_Chat-List_Host-Chats', _state(host: true)));
    testWidgets(
      'Host-Requests',
      (t) => _frame(t, '27_Chat-List_Host-Requests', _state(host: true, tab: ChatListTab.requests)),
    );
    testWidgets(
      'Requests-Empty',
      (t) => _frame(
        t,
        '27_Chat-List_Requests-Empty',
        _state(host: true, tab: ChatListTab.requests, requests: _noRequests),
      ),
    );
    testWidgets('Host-Chat-Off', (t) => _frame(t, '27_Chat-List_Host-Chat-Off', _state(host: true, chatOff: true)));
  });
}
