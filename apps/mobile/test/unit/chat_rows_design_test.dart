import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/chat/data/chat_models.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_controller.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_view.dart';
import 'package:dilki_mobile/features/hosts/widgets/host_bits.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/inputs/dilki_input.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

final _now = DateTime(2026, 12, 4, 9, 46);
final _photos = <String, ImageProvider>{
  'giri': MemoryImage(File('test/fixtures/photos/rohan.jpg').readAsBytesSync()),
  'nidhi': MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync()),
};

ChatSummary _chat(String id, String name, String preview, {int unread = 0, bool muted = false}) => ChatSummary(
  id: id,
  peer: ChatPeer(id: 'peer-$id', name: name, photoUrl: id, verified: false),
  lastMessage: ChatPreview(text: preview, at: _now.subtract(const Duration(minutes: 1))),
  unreadCount: unread,
  typing: false,
  muted: muted,
);

ChatRequest _request(String id, String name, String preview, {int? tier, bool newUser = false}) => ChatRequest(
  id: id,
  user: ChatPeer(id: 'peer-$id', name: name, photoUrl: id, verified: false),
  rechargedTier: tier,
  newUser: newUser,
  preview: preview,
  createdAt: _now.subtract(const Duration(minutes: 2)),
);

final _conversations = [
  _chat('giri', 'Giri', 'Hi, how are you?', unread: 1),
  _chat('nidhi', 'Nidhi M', 'I’ll be back in a few minutes.', unread: 3),
  _chat('sonu', 'Sonu M', 'Okay, thank you!', muted: true),
  _chat('priya', 'Priya', 'See you soon'),
];
final _requests = [
  _request('giri', 'Giri', 'Hi, how are you?'),
  _request('nidhi', 'Ananya', 'Hello! Would love to chat.'),
];

ChatListState _state({
  bool host = true,
  bool requests = false,
  List<ChatSummary>? chats,
  List<ChatRequest>? items,
  Set<String> busy = const {},
  String? swipe,
  bool chatOff = false,
  AppFailure? preferenceFailure,
}) => ChatListState(
  host: host,
  tab: requests ? ChatListTab.requests : ChatListTab.chats,
  query: '',
  chats: PagedLoaded(items: chats ?? _conversations, nextCursor: null),
  notices: const PagedLoaded(items: <SystemNotice>[], nextCursor: null),
  requests: host ? RequestsLoaded(ChatRequests(items: items ?? _requests, expiryDays: 7), busy: busy) : null,
  preferenceLoaded: true,
  chatOff: chatOff,
  preferenceFailure: preferenceFailure,
  openSwipe: swipe,
);

Future<void> _pump(
  WidgetTester tester,
  ChatListState state, {
  Locale locale = const Locale('en'),
  Size size = const Size(390, 844),
  double textScale = 1,
  ChatImage? image,
  ValueNotifier<ImageProvider?>? photoState,
  ValueChanged<ChatRequest>? onAccept,
  ValueChanged<ChatRequest>? onDecline,
  ValueChanged<String?>? onSwipe,
  ValueChanged<ChatSummary>? onMute,
  ValueChanged<ChatSummary>? onDelete,
  bool requestControl = false,
}) async {
  final search = TextEditingController();
  final focus = FocusNode();
  addTearDown(search.dispose);
  addTearDown(focus.dispose);
  final source = photoState ?? ValueNotifier<ImageProvider?>(null);
  if (photoState == null) addTearDown(source.dispose);
  await pumpFrame(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: ValueListenableBuilder<ImageProvider?>(
            valueListenable: source,
            builder: (_, photo, _) => ChatListView(
              state: state,
              deviceOnline: true,
              now: _now,
              image: photoState == null ? image ?? (url) => _photos[url] : (_) => photo,
              searchController: search,
              searchFocus: focus,
              onQuery: (_) {},
              onTab: (_) {},
              onChat: (_) {},
              onSwipe: onSwipe ?? (_) {},
              onMute: onMute ?? (_) {},
              onDelete: onDelete ?? (_) {},
              onAccept: onAccept ?? (_) {},
              onDecline: onDecline ?? (_) {},
              onTurnOn: () {},
              onExplore: () {},
              onRetry: () {},
              onRefresh: () async {},
              onNearEnd: () {},
              onRequestPreference: requestControl ? (_) {} : null,
              showNotices: false,
            ),
          ),
        ),
      ),
    ),
    locale: locale,
    size: size,
  );
  await tester.pump();
}

Finder _key(String value) => find.byKey(ValueKey(value));
Finder _rich(String value) => find.descendant(of: _key(value), matching: find.byType(RichText));

void main() {
  testWidgets('search follows the header without request switches, explanatory text or preference banners', (
    tester,
  ) async {
    for (final host in [false, true]) {
      for (final callback in [false, true]) {
        await _pump(
          tester,
          _state(host: host, chatOff: true, preferenceFailure: const NetworkFailure()),
          requestControl: callback,
        );
        final l = AppLocalizations.of(tester.element(find.byType(ChatListView)));
        expect(find.byType(SwitchListTile), findsNothing);
        expect(find.byType(Switch), findsNothing);
        expect(find.text(l.chatAcceptRequests), findsNothing);
        expect(find.text(l.chatAcceptRequestsBody), findsNothing);
        expect(find.text(l.chatConvActionFailed), findsNothing);
        expect(find.text(l.chatListChatOff), findsNothing);
        expect(find.text(l.chatListTurnOn), findsNothing);
        expect(tester.getTopLeft(find.byType(DilkiTextInput)).dy, ChatListView.contentTop + 12);
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('flat rows align 52 px photos, names, times and blue unread circles for both roles', (tester) async {
    for (final host in [false, true]) {
      await _pump(tester, _state(host: host));
      final avatar = tester.getRect(_key('chat-avatar:giri'));
      final name = tester.getRect(_key('chat-name:giri'));
      final time = tester.getRect(_key('chat-time:giri'));
      final count = tester.getRect(_key('chat-unread:giri'));
      final divider = tester.getRect(_key('chat-divider:giri'));
      expect(avatar.size, const Size(52, 52));
      expect(avatar.left, 24);
      expect(name.left, 90);
      expect(time.right, 366);
      expect(count.right, time.right);
      expect(count.top, greaterThan(time.bottom));
      expect(count.size, const Size(20, 20));
      expect(divider.left, name.left);
      expect(divider.right, time.right);
      expect(tester.getSize(_key('chat:giri')).height, 80);
      expect(tester.getTopLeft(_key('chat:nidhi')).dy - tester.getTopLeft(_key('chat:giri')).dy, 80);
      expect(find.descendant(of: _key('chat:giri'), matching: find.byType(Glass)), findsNothing);
      expect(tester.widget<FText>(_key('chat-name:giri')).weight, FontWeight.w700);
      expect(tester.widget<FText>(_key('chat-name:sonu')).weight, FontWeight.w600);
      expect(tester.widget<FText>(_key('chat-time:giri')).color, AppColors.blue);
      expect(tester.widget<FText>(_key('chat-time:sonu')).color, AppColors.tertiary);
      expect(_key('chat-unread:sonu'), findsNothing);
      final badge = tester.widget<Container>(_key('chat-unread:giri'));
      expect((badge.decoration! as BoxDecoration).color, AppColors.blue);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('long names and previews truncate once without displacing time or unread count', (tester) async {
    final long = _chat(
      'long',
      'A very long conversation name repeated across the row',
      'A long preview ' * 30,
      unread: 120,
    );
    await _pump(tester, _state(chats: [long]), size: const Size(320, 720), textScale: 1.3);
    expect(tester.widget<FText>(_key('chat-name:long')).maxLines, 1);
    expect(tester.widget<FText>(_key('chat-preview:long')).maxLines, 1);
    expect(tester.renderObject<RenderParagraph>(_rich('chat-name:long')).didExceedMaxLines, isTrue);
    expect(tester.renderObject<RenderParagraph>(_rich('chat-preview:long')).didExceedMaxLines, isTrue);
    expect(tester.getRect(_key('chat-time:long')).right, 296);
    expect(tester.getRect(_key('chat-unread:long')).right, 296);
    final l = AppLocalizations.of(tester.element(find.byType(ChatListView)));
    expect(find.text(l.navBadgeOverflow), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('real fixture ImageProviders render in both inbox roles and request photos', (tester) async {
    for (final host in [false, true]) {
      await _pump(tester, _state(host: host));
      final photo = find.descendant(of: _key('chat-avatar:giri'), matching: find.byType(RawImage));
      expect(photo, findsOneWidget);
      expect(tester.widget<RawImage>(photo).image, isNotNull);
    }
    await _pump(tester, _state(requests: true));
    final photo = find.descendant(of: _key('request-avatar:giri'), matching: find.byType(RawImage));
    expect(tester.widget<RawImage>(photo).image, isNotNull);
    expect(tester.getSize(_key('request-avatar:giri')), const Size(64, 64));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed photo decodes to an initial without an unhandled image error', (tester) async {
    final source = ValueNotifier<ImageProvider?>(_photos['giri']);
    addTearDown(source.dispose);
    final invalid = MemoryImage(Uint8List.fromList([0, 1, 2, 3]));
    await _pump(tester, _state(chats: [_conversations.first]), photoState: source);
    // Swap after the frame harness's successful precache pass, so only the widget
    // owns the failed image stream and must supply its own fallback.
    source.value = invalid;
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump();
    expect(find.descendant(of: _key('chat-avatar:giri'), matching: find.text('G')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('request actions follow preview text and retain compact pills with 48 px targets', (tester) async {
    final accepted = <String>[], declined = <String>[];
    await _pump(
      tester,
      _state(requests: true),
      onAccept: (request) => accepted.add(request.id),
      onDecline: (request) => declined.add(request.id),
    );
    final name = tester.getRect(_key('request-name:giri'));
    final preview = tester.getRect(_key('request-preview:giri'));
    final accept = tester.getRect(_key('request-accept:giri'));
    final decline = tester.getRect(_key('request-decline:giri'));
    final pill = tester.getRect(
      find.descendant(of: _key('request-accept:giri'), matching: _key('request-accept-pill')),
    );
    final declinePillFinder = find.descendant(of: _key('request-decline:giri'), matching: _key('request-decline-pill'));
    final declinePill = tester.getRect(declinePillFinder);
    expect(name.left, 102);
    expect(preview.left, name.left);
    expect(accept.left, preview.left);
    expect(accept.top, greaterThanOrEqualTo(preview.bottom));
    expect(decline.top, accept.top);
    expect(decline.left, greaterThan(accept.right));
    expect(accept.height, greaterThanOrEqualTo(48));
    expect(decline.height, greaterThanOrEqualTo(48));
    expect(pill.size, const Size(104, 34));
    expect(declinePill.size, pill.size);
    expect((tester.widget<Container>(declinePillFinder).decoration! as BoxDecoration).color, AppColors.error);
    final declineLabel = tester.widget<FText>(find.descendant(of: declinePillFinder, matching: find.byType(FText)));
    expect(declineLabel.color, AppColors.white);
    expect(tester.getRect(_key('request-divider:giri')).left, name.left);
    expect(find.descendant(of: _key('request:giri'), matching: find.byType(Glass)), findsNothing);
    final l = AppLocalizations.of(tester.element(find.byType(ChatListView)));
    await tester.tap(find.bySemanticsLabel(l.chatListAcceptLabel('Giri')));
    await tester.tap(find.bySemanticsLabel(l.chatListDeclineLabel('Giri')));
    expect(accepted, ['giri']);
    expect(declined, ['giri']);
    await _pump(
      tester,
      _state(requests: true, busy: {'giri'}),
      onAccept: (request) => accepted.add(request.id),
      onDecline: (request) => declined.add(request.id),
    );
    expect(find.descendant(of: _key('request-accept:giri'), matching: find.byType(DilkiSpinner)), findsOneWidget);
    final disabledAccept = tester.widget<Tap>(
      find.descendant(of: _key('request-accept:giri'), matching: find.byType(Tap)),
    );
    final disabledDecline = tester.widget<Tap>(
      find.descendant(of: _key('request-decline:giri'), matching: find.byType(Tap)),
    );
    expect(disabledAccept.onTap, isNull);
    expect(disabledDecline.onTap, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('swipe actions and unread semantics stay available on flat rows', (tester) async {
    final semantics = tester.ensureSemantics();
    try {
      final swipes = <String?>[], muted = <String>[], deleted = <String>[];
      await _pump(tester, _state(), onSwipe: swipes.add);
      await tester.drag(_key('chat:giri'), const Offset(-80, 0));
      expect(swipes, ['giri']);
      await _pump(
        tester,
        _state(swipe: 'giri'),
        onMute: (chat) => muted.add(chat.id),
        onDelete: (chat) => deleted.add(chat.id),
      );
      final l = AppLocalizations.of(tester.element(find.byType(ChatListView)));
      final rowTap = find.descendant(of: _key('chat:giri'), matching: find.byType(Tap)).last;
      expect(tester.getSemantics(rowTap).getSemanticsData().label, contains(l.chatListUnread(1)));
      await tester.tap(find.bySemanticsLabel(l.chatListMute));
      await tester.tap(find.bySemanticsLabel(l.chatListDelete));
      expect(muted, ['giri']);
      expect(deleted, ['giri']);
      expect(tester.takeException(), isNull);
    } finally {
      semantics.dispose();
    }
  });

  for (final language in ['en', 'hi', 'kn', 'ta', 'te']) {
    testWidgets('320 px $language rows and requests support large text without overflow', (tester) async {
      final longName = switch (language) {
        'hi' => 'बहुत लंबे नाम वाला उपयोगकर्ता',
        'kn' => 'ಬಹಳ ಉದ್ದವಾದ ಹೆಸರಿನ ಬಳಕೆದಾರ',
        'ta' => 'மிகவும் நீளமான பெயர் கொண்ட பயனர்',
        'te' => 'చాలా పొడవైన పేరు ఉన్న వినియోగదారు',
        _ => 'Someone with a very long profile name',
      };
      final preview = '$longName $longName $longName';
      await _pump(
        tester,
        _state(chats: [_chat('long', longName, preview, unread: 3)]),
        locale: Locale(language),
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      await _pump(
        tester,
        _state(
          requests: true,
          items: [_request('long', longName, preview, tier: 5000), _request('new', longName, preview, newUser: true)],
        ),
        locale: Locale(language),
        size: const Size(320, 640),
        textScale: 1.3,
      );
      expect(tester.widget<FText>(_key('request-preview:long')).maxLines, 2);
      expect(tester.getRect(_key('request-accept:long')).height, greaterThanOrEqualTo(48));
      expect(tester.getRect(_key('request-decline:long')).height, greaterThanOrEqualTo(48));
      expect(tester.getRect(_key('request-accept:long')).width, greaterThanOrEqualTo(104));
      expect(tester.getRect(_key('request-decline:long')).width, greaterThanOrEqualTo(104));
      expect(tester.getSize(_key('request-avatar:long')), const Size(64, 64));
      expect(tester.getRect(_key('request-divider:long')).left, 102);
      expect(tester.getRect(_key('request:long')).height, greaterThan(120));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('write approved-row review fixtures', (tester) async {
    final directory = Directory('build/chat-rows-design')..createSync(recursive: true);
    for (final entry in <String, ChatListState>{
      'user-chats': _state(host: false),
      'user-requests-empty': _state(host: false, requests: true),
      'host-chats': _state(),
      'host-requests': _state(requests: true),
    }.entries) {
      // A fresh root avoids retaining unchanged image/text layers between captures.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await _pump(tester, entry.value, requestControl: entry.value.host);
      File('${directory.path}/${entry.key}.png').writeAsBytesSync(img.encodePng(await captureFrame(tester)));
      expect(tester.takeException(), isNull);
    }
  });
}
