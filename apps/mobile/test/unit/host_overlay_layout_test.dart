import 'dart:io';

import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:dilki_mobile/shared/widgets/hosts/status_badge.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

// These illustrative records are confined to the layout test. The live feed remains API-backed.
const _hosts = [
  FeedHost(
    id: 'preview-1',
    name: 'Shreya M',
    age: 18,
    photoUrl: 'v1-female-01',
    presence: HostPresence.online,
    countryCode: 'IN',
    state: 'Chhattisgarh',
    languages: ['Hindi', 'Telugu'],
    voiceRate: 1,
    videoRate: 3,
    chatEnabled: true,
  ),
  FeedHost(
    id: 'preview-2',
    name: 'Ananya R',
    age: 24,
    photoUrl: 'v1-female-02',
    presence: HostPresence.offline,
    countryCode: 'IN',
    state: 'Karnataka',
    languages: ['Kannada', 'English'],
    voiceRate: null,
    videoRate: null,
  ),
];

Widget _home(Map<String, ImageProvider> photos, {double textScale = 1}) => Builder(
  builder: (context) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: HomeView(
      name: 'Shreya M',
      initial: 'S',
      avatar: photos[_hosts.first.photoUrl],
      balance: '≈66.18',
      feed: const HomeFeedUi(banners: [], hosts: _hosts),
      notice: null,
      filterCount: 0,
      image: (url) => photos[url],
      onAvatar: () {},
      onBalance: () {},
      onFilters: () {},
      onBanner: (_) {},
      onHost: (_) {},
      onCall: (_, _) {},
      onMessage: (_) {},
      onQuickMatch: () {},
      onRefresh: () async {},
      onNearEnd: () {},
    ),
  ),
);

void main() {
  for (final size in [const Size(390, 844), const Size(448, 997)]) {
    testWidgets('two complete portrait cards fit above floating controls at $size', (tester) async {
      final photos = {
        for (final host in _hosts)
          host.photoUrl!: MemoryImage(File('assets/avatars/${host.photoUrl}.webp').readAsBytesSync()),
      };
      await pumpFrame(
        tester,
        Scaffold(
          body: AppShellView(tab: ShellTab.explore, unreadChats: 0, onTab: (_) {}, child: _home(photos)),
        ),
        size: size,
      );

      final cards = find.byType(HostListCard);
      expect(cards, findsNWidgets(2));
      final first = tester.getRect(cards.first), second = tester.getRect(cards.last);
      final quickMatch = tester.getRect(find.bySemanticsLabel('Quick Match'));
      final navigation = tester.getRect(find.byType(DilkiBottomNav));
      expect(first.width, size.width - 32);
      expect(first.left, 16);
      expect(second.top - first.bottom, 8);
      expect(second.bottom, lessThanOrEqualTo(quickMatch.top - 12));
      expect(quickMatch.bottom, lessThanOrEqualTo(navigation.top - 8));
      expect(find.text('All hosts'), findsNothing);
      expect(find.text('Hi, Shreya M'), findsOneWidget);
      expect(find.text('Welcome back 👋'), findsOneWidget);
      expect(find.text('66.18'), findsOneWidget);
      expect(find.text('≈66.18'), findsNothing);
      expect(find.text('Voice'), findsNWidgets(2));
      expect(find.text('Video'), findsNWidgets(2));
      expect(find.text('1/min'), findsOneWidget);
      expect(find.text('3/min'), findsOneWidget);
      for (final name in ['Shreya M, 18', 'Ananya R, 24']) {
        final card = find.ancestor(of: find.text(name), matching: find.byType(HostListCard));
        final photo = find.descendant(of: card, matching: find.byKey(const ValueKey('host-card-photo')));
        final bounds = tester.getRect(photo);
        final status = tester.getRect(find.descendant(of: card, matching: find.byType(StatusBadge)));
        expect(status.left, bounds.left + 10);
        expect(status.top, bounds.top + 10);
        expect(bounds.left - tester.getRect(card).left, 6);
        expect(bounds.width, tester.getRect(card).width - 12);
        expect(bounds.contains(tester.getCenter(find.text(name))), isTrue);
        for (final label in [
          'Voice call ${name.split(',').first}',
          'Video call ${name.split(',').first}',
          'Message ${name.split(',').first}',
        ]) {
          final action = tester.getRect(find.bySemanticsLabel(label));
          expect(action.height, 48);
          expect(bounds.contains(action.center), isTrue);
        }
      }
      expect(tester.takeException(), isNull);
      if (const bool.fromEnvironment('WRITE_HOST_PREVIEWS')) {
        final screenshot = await captureFrame(tester);
        final output = File('build/previews/home-host-overlay-${size.width.toInt()}.png');
        output.parent.createSync(recursive: true);
        output.writeAsBytesSync(image.encodePng(screenshot));
      }
    });
  }

  testWidgets('compact localized home keeps enlarged text and actions inside the card', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await pumpFrame(
        tester,
        Scaffold(body: _home(const {}, textScale: 1.8)),
        locale: locale,
        size: const Size(320, 568),
      );
      final l = lookupAppLocalizations(locale);
      final card = find.byType(HostListCard).first;
      final photo = tester.getRect(find.descendant(of: card, matching: find.byKey(const ValueKey('host-card-photo'))));
      expect(tester.getRect(find.text(l.dashWelcomeBack)).bottom, lessThan(tester.getRect(card).top));
      for (final label in [
        l.homeCardVoiceCall(_hosts.first.name),
        l.homeCardVideoCall(_hosts.first.name),
        l.homeCardMessage(_hosts.first.name),
      ]) {
        final bounds = tester.getRect(find.bySemanticsLabel(label));
        expect(photo.contains(bounds.topLeft), isTrue);
        expect(photo.contains(bounds.bottomRight), isTrue);
      }
      expect(tester.takeException(), isNull);
    }
  });
}
