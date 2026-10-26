@Tags(['parity'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/network/json.dart';
import 'package:frndu_mobile/core/theme/app_effects.dart';
import 'package:frndu_mobile/features/home/data/feed_repository.dart';
import 'package:frndu_mobile/features/home/home_view.dart';
import 'package:frndu_mobile/shared/widgets/hosts/status_badge.dart';

import '../support/frame_harness.dart';

// 13 Home Feed, 13.1 Quick Match Picker and 15 Matching Radar. Sample data lives here only.

final _photos = {
  for (final f in ['priya', 'ananya', 'priya_full', 'ananya_alt', 'priya_alt', 'rohan'])
    'https://cdn.test/$f.jpg': MemoryImage(File('test/fixtures/home/$f.jpg').readAsBytesSync()),
};
ImageProvider? _image(String? url) => url == null ? null : _photos[url];

FeedHost _host(
  String id,
  String name,
  String img,
  List<String> langs,
  int? voice,
  int? video,
  String presence,
  double rating,
) => FeedHost.fromJson(
  Json({
    'id': id,
    'name': name,
    'photo_url': 'https://cdn.test/$img.jpg',
    'presence': presence,
    'country': 'IN',
    'languages': langs,
    'rating': rating,
    'voice_rate': voice,
    'video_rate': video,
  }),
);

final _hosts = [
  _host('h1', 'Priya', 'priya', ['Hindi', 'English'], 40, 80, 'ONLINE', 4.8),
  _host('h2', 'Ananya', 'ananya', ['Kannada', 'English', 'Hindi'], 30, 60, 'ONLINE', 4.6),
  _host('h3', 'Meera', 'priya_full', ['Tamil', 'English'], 50, null, 'BUSY', 4.9),
  _host('h4', 'Sana', 'ananya_alt', ['Urdu', 'Hindi'], 40, 90, 'ONLINE', 4.7),
  _host('h5', 'Riya', 'priya_alt', ['Bengali', 'Hindi'], 35, 70, 'OFFLINE', 4.5),
  _host('h6', 'Kavya', 'ananya', ['Telugu', 'English'], 45, 85, 'ONLINE', 4.8),
];

const _banner = FeedBanner(
  id: 'b1',
  title: 'Meet Priya tonight',
  body: 'Video calls from 80 per min. Say hello.',
  cta: 'Say hi',
  imageUrl: 'https://cdn.test/priya.jpg',
  target: '16',
  hostId: 'h1',
);

const _allCategories = FeedCategory.values;

HomeFeedUi _feed({
  List<FeedHost>? hosts,
  FeedCategory category = FeedCategory.popular,
  List<FeedCategory> categories = _allCategories,
  bool refreshing = false,
  bool loadingMore = false,
}) {
  final hs = hosts ?? _hosts;
  return HomeFeedUi(
    banners: const [_banner, _banner, _banner],
    categories: categories,
    category: category,
    featured: hs.take(3).toList(),
    hosts: hs.length > 3 ? [...hs.skip(3), ...hs.take(3)] : const [],
    refreshing: refreshing,
    loadingMore: loadingMore,
  );
}

Future<void> _noop() async {}

Widget _home({HomeFeedUi? feed, String balance = '1,250', HomeNotice? notice, int filters = 0, double scroll = 0}) =>
    HomeView(
      initial: 'A',
      avatar: null,
      balance: balance,
      feed: feed,
      notice: notice,
      filterCount: filters,
      image: _image,
      onAvatar: () {},
      onBalance: () {},
      onSearch: () {},
      onFilters: () {},
      onBanner: (_) {},
      onCategory: (_) {},
      onHost: (_) {},
      onQuickMatch: () {},
      onRefresh: _noop,
      onNearEnd: () {},
      scrollController: ScrollController(initialScrollOffset: scroll),
    );

/// The app shell (00, worker p2a) draws the tab bar and its Cream fade over 13. The fade is
/// drawn here so the Quick Match area composes as in the frames; the bar itself is masked
/// ([_barMask]) because its goldens live with the shell.
Widget _inShell(Widget screen) => Stack(
  fit: StackFit.expand,
  children: [
    screen,
    const Positioned(left: 0, right: 0, top: 694, height: 150, child: CustomPaint(painter: _ShellFade())),
  ],
);

class _ShellFade extends CustomPainter {
  const _ShellFade();
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..shader = AppGradients.fade.shader(r));
  }

  @override
  bool shouldRepaint(_ShellFade old) => false;
}

/// The bottom navigation bar of 00 (tested in the shell's goldens).
const _barMask = Rect.fromLTWH(0, 744, 390, 100);

Future<void> _expect(WidgetTester t, String frame, Widget screen, {List<Rect> masks = const [_barMask]}) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: screen));
  await expectParity(t, frame, masks: masks);
}

void main() {
  group('13 Home Feed', () {
    Future<void> home(WidgetTester t, String state, Widget w) => _expect(t, '13_Home-Feed_$state', _inShell(w));

    testWidgets('Loading', (t) => home(t, 'Loading', _home()));
    testWidgets('Default', (t) => home(t, 'Default', _home(feed: _feed())));
    testWidgets('Scrolled', (t) => home(t, 'Scrolled', _home(feed: _feed(), scroll: 300)));
    testWidgets(
      'Filters-Active',
      (t) => home(
        t,
        'Filters-Active',
        _home(
          feed: _feed(hosts: _hosts.where((h) => h.videoRate != null).toList(), category: FeedCategory.video),
          filters: 2,
        ),
      ),
    );
    testWidgets('Load-More', (t) => home(t, 'Load-More', _home(feed: _feed(loadingMore: true), scroll: 700)));
    testWidgets('Pull-To-Refresh', (t) => home(t, 'Pull-To-Refresh', _home(feed: _feed(refreshing: true))));
    testWidgets('Empty', (t) => home(t, 'Empty', _home(feed: _feed(hosts: const []))));
    testWidgets('Offline-Cached', (t) => home(t, 'Offline-Cached', _home(feed: _feed(), notice: HomeNotice.offline)));
    testWidgets(
      'Guest-Verification-Pending',
      (t) => home(t, 'Guest-Verification-Pending', _home(feed: _feed(), notice: HomeNotice.guestPending)),
    );
    testWidgets('Balance-Zero', (t) => home(t, 'Balance-Zero', _home(feed: _feed(), balance: '0')));
    testWidgets('Balance-Five-Digit', (t) => home(t, 'Balance-Five-Digit', _home(feed: _feed(), balance: '12,480')));
    testWidgets('Long-Name-Missing-Photo', (t) {
      final long = FeedHost.fromJson(
        Json({
          'id': 'h1',
          'name': 'Priyanka Venkataraman',
          'photo_url': 'https://cdn.test/priya.jpg',
          'presence': 'ONLINE',
          'country': 'IN',
          'languages': ['Hindi', 'English', 'Tamil', 'Telugu'],
          'rating': 4.8,
          'voice_rate': 40,
          'video_rate': 80,
        }),
      );
      final a = _hosts[1];
      final missing = FeedHost(
        id: a.id,
        name: a.name,
        photoUrl: null,
        presence: a.presence,
        countryCode: a.countryCode,
        languages: a.languages,
        rating: a.rating,
        voiceRate: a.voiceRate,
        videoRate: a.videoRate,
      );
      final feed = HomeFeedUi(
        banners: const [_banner, _banner, _banner],
        categories: _allCategories,
        category: FeedCategory.popular,
        featured: [long, missing, _hosts[2]],
        hosts: [..._hosts.skip(3), _hosts[0], _hosts[1], _hosts[2]],
      );
      return home(t, 'Long-Name-Missing-Photo', _home(feed: feed));
    });
    testWidgets(
      'Without-Nearby',
      (t) => home(t, 'Without-Nearby', _home(feed: _feed(categories: _allCategories.take(4).toList()))),
    );
    testWidgets(
      'Busy-Status-Change',
      (t) => home(
        t,
        'Busy-Status-Change',
        _home(feed: _feed(hosts: [_hosts[0].withPresence(HostPresence.busy), ..._hosts.skip(1)])),
      ),
    );
  });
}
