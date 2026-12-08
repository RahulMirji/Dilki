import 'package:dilki_mobile/core/network/json.dart';
import 'package:dilki_mobile/features/home/data/feed_repository.dart';
import 'package:dilki_mobile/features/home/home_header.dart';
import 'package:dilki_mobile/features/home/home_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/hosts/diamond_pill.dart';
import 'package:dilki_mobile/shared/widgets/hosts/host_list_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

final _host = FeedHost.fromJson(
  Json({
    'id': 'h1',
    'name': 'Host',
    'photo_url': null,
    'presence': 'OFFLINE',
    'country': 'IN',
    'state': 'Karnataka',
    'languages': ['Hindi'],
    'rating': null,
    'voice_rate': 10,
    'video_rate': 60,
  }),
);

Widget _home({String name = 'Shree Ram Chandrashekar', VoidCallback? onBalance, VoidCallback? onFilters}) => HomeView(
  name: name,
  initial: 'S',
  avatar: null,
  balance: '9,99,999',
  feed: HomeFeedUi(banners: const [], hosts: [_host]),
  notice: null,
  filterCount: 0,
  image: (_) => null,
  onAvatar: () {},
  onBalance: onBalance ?? () {},
  onFilters: onFilters ?? () {},
  onBanner: (_) {},
  onHost: (_) {},
  onCall: (_, _) {},
  onMessage: (_) {},
  onQuickMatch: () {},
  onRefresh: () async {},
  onNearEnd: () {},
);

void main() {
  for (final locale in AppLocalizations.supportedLocales) {
    for (final width in [320.0, 360.0, 390.0, 448.0]) {
      testWidgets('full greeting and controls fit ${locale.languageCode} at $width with large text', (t) async {
        t.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpFrame(t, _home(), size: Size(width, 844), locale: locale);
        await t.pumpAndSettle();
        final header = t.getRect(find.byType(HomeHeader));
        final firstCard = t.getRect(find.byType(HostListCard).first);
        expect(firstCard.top, greaterThanOrEqualTo(header.bottom + 8));
        final greeting = find.byWidgetPredicate(
          (w) => w is Text && (w.data ?? w.textSpan?.toPlainText() ?? '').contains('Shree Ram Chandrashekar'),
        );
        expect(greeting, findsOneWidget);
        final text = t.widget<Text>(greeting);
        expect(text.maxLines, isNull);
        expect(text.overflow, isNot(TextOverflow.ellipsis));
        expect(t.getRect(greeting).left, greaterThanOrEqualTo(header.left));
        expect(t.getRect(greeting).right, lessThanOrEqualTo(header.right + .1));
        expect(t.getRect(find.byType(DiamondPill)).bottom, lessThanOrEqualTo(header.bottom + .1));
        expect(t.takeException(), isNull);
      });
    }
  }

  testWidgets('narrow header reflows, keeps actions, and expands back on a wider screen', (t) async {
    var balances = 0, filters = 0;
    for (final width in [320.0, 448.0]) {
      await pumpFrame(
        t,
        _home(name: 'Aarav', onBalance: () => balances++, onFilters: () => filters++),
        size: Size(width, 844),
      );
      await t.pumpAndSettle();
      final header = find.byType(HomeHeader);
      final layout = HomeHeaderScope.of(t.element(header));
      expect(layout.stacked, width == 320);
      await t.tap(find.byType(DiamondPill));
      await t.tap(find.bySemanticsLabel(AppLocalizations.of(t.element(header)).homeFilters));
      expect(t.takeException(), isNull);
    }
    expect(balances, 2);
    expect(filters, 2);
  });
}
