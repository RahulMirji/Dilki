@Tags(['parity'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/hosts/data/hosts_models.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_controller.dart';
import 'package:frndu_mobile/features/hosts/profile/host_profile_view.dart';
import 'package:frndu_mobile/features/hosts/search/filter_search_controller.dart';
import 'package:frndu_mobile/features/hosts/search/filter_search_view.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';
import 'package:frndu_mobile/shared/widgets/sheets/frndu_sheet.dart';

import '../fixtures/hosts/hosts_fixtures.dart';
import '../support/frame_harness.dart';

// 14 Filter & Search and 16 Host Profile, filled with the frames' sample hosts.

void _noop() {}

final _photos = <String, ImageProvider>{};
ImageProvider? _photo(String? url) {
  if (url == null) return null;
  final file = File('test/fixtures/hosts/$url');
  if (!file.existsSync()) return null;
  return _photos.putIfAbsent(url, () => MemoryImage(file.readAsBytesSync()));
}

Widget _scaffold(Widget child) => Scaffold(resizeToAvoidBottomInset: false, body: child);

// ---------------------------------------------------------------- 14

Future<void> _search(
  WidgetTester t,
  String frame,
  FilterSearchState state, {
  bool online = true,
  String query = '',
}) async {
  final controller = TextEditingController(text: query);
  final focus = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focus.dispose);
  await pumpFrame(
    t,
    _scaffold(
      FrnduBackground(
        child: FilterSearchView(
          state: state,
          online: online,
          queryController: controller,
          queryFocus: focus,
          photoOf: _photo,
          onClose: _noop,
          onQuery: (_) {},
          onRecent: (_) {},
          onClearRecent: _noop,
          onMode: (_) {},
          onLanguage: (_) {},
          onShowAllLanguages: _noop,
          onAgeGroup: (_) {},
          onApply: _noop,
          onReset: _noop,
          onRetry: _noop,
          onHost: (_) {},
        ),
      ),
    ),
  );
  if (query.isNotEmpty) {
    await t.showKeyboard(find.byType(TextField).first);
    await t.pump();
  }
  // Behind the sheet the frames draw 13 Home (another worker's screen): masked.
  final sheetTop = t.getTopLeft(find.byType(FrnduSheet)).dy;
  // Declared chip deviation (as 06 and 09A, test/parity/README.md): the generator sizes chips
  // with estimated text widths, so chips and their labels sit a few px off. The recent-search
  // row is compared up to its first chip; the language chips are masked.
  final chipMasks = [
    for (final e in find.byType(Wrap).evaluate())
      if (e.renderObject case final RenderBox box when box.hasSize)
        Rect.fromLTWH(70, box.localToGlobal(Offset.zero).dy - 2, 320, box.size.height + 4),
  ];
  await expectParity(t, frame, masks: [Rect.fromLTWH(0, 0, 390, sheetTop), ...chipMasks]);
}

FilterSearchState _filters({
  CallModeFilter mode = CallModeFilter.all,
  Set<String> langs = const {},
  Set<String> ages = const {},
  bool withAges = false,
  SearchPhase search = const SearchIdle(),
  String query = '',
}) => FilterSearchState(
  load: FiltersReady(sampleFilters(ageGroups: withAges)),
  mode: mode,
  languages: langs,
  ageGroups: ages,
  query: query,
  search: search,
);

// ---------------------------------------------------------------- 16

Future<void> _profile(
  WidgetTester t,
  String frame, {
  ProfileLoad? load,
  double scroll = 0,
  bool online = true,
  ProfileToast? toast,
  bool overflow = false,
}) async {
  final scrollController = ScrollController(initialScrollOffset: scroll);
  addTearDown(scrollController.dispose);
  final view = HostProfileView(
    state: HostProfileState(load: load ?? ProfileReady(sampleProfile()), toast: toast),
    online: online,
    now: sampleNow,
    scrollController: scrollController,
    photoOf: _photo,
    onBack: _noop,
    onFavorite: _noop,
    onMore: _noop,
    onPlayIntro: _noop,
    onReadMore: _noop,
    onShowMoreReviews: _noop,
    onMessage: _noop,
    onCall: (_) {},
    onRetry: _noop,
  );
  await pumpFrame(
    t,
    _scaffold(
      overflow
          ? Stack(
              fit: StackFit.expand,
              children: [
                view,
                ColoredBox(color: AppColors.scrim),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: HostOverflowSheet(onReport: _noop, onBlock: _noop),
                ),
              ],
            )
          : view,
    ),
  );
  // Declared deviations (test/parity/README.md): the language chips sit a few px off (tw()
  // widths, as on 06 / 09A / 14), and the frame's fourth bio line is the generator's spill-over
  // "I…" while the app shows the real fourth line. Both are masked, the rest is compared.
  final declared = <Rect>[
    for (final e in find.byType(Wrap).evaluate())
      if (e.renderObject case final RenderBox box when box.hasSize && box.attached)
        Rect.fromLTWH(24, box.localToGlobal(Offset.zero).dy - 2, 366, box.size.height + 4),
    for (final e in find.textContaining('Hi, I am Priya').evaluate())
      if (e.renderObject case final RenderBox box when box.hasSize && box.size.height > 70)
        Rect.fromLTWH(24, box.localToGlobal(Offset.zero).dy + box.size.height - 24, 366, 26),
  ];
  await expectParity(t, frame, masks: declared);
}

void main() {
  group('14 Filter & Search', () {
    testWidgets('Default', (t) => _search(t, '14_Filter-Search_Default', _filters()));
    testWidgets(
      'Filters-Changed',
      (t) => _search(t, '14_Filter-Search_Filters-Changed', _filters(mode: CallModeFilter.video, langs: {'hi', 'kn'})),
    );
    testWidgets('Nothing-Selected', (t) => _search(t, '14_Filter-Search_Nothing-Selected', _filters()));
    testWidgets(
      'Searching',
      (t) => _search(
        t,
        '14_Filter-Search_Searching',
        _filters(search: const SearchRunning(), query: 'Pri'),
        query: 'Pri',
      ),
    );
    testWidgets(
      'Results',
      (t) => _search(
        t,
        '14_Filter-Search_Results',
        _filters(search: SearchResults(sampleResults()), query: 'Pri'),
        query: 'Pri',
      ),
    );
    testWidgets(
      'No-Results',
      (t) => _search(
        t,
        '14_Filter-Search_No-Results',
        _filters(search: const SearchNoResults(), query: 'Zxq'),
        query: 'Zxq',
      ),
    );
    testWidgets('Offline', (t) => _search(t, '14_Filter-Search_Offline', _filters(), online: false));
    testWidgets('Error', (t) => _search(t, '14_Filter-Search_Error', const FilterSearchState(load: FiltersFailed())));
    testWidgets(
      'Q2-Age-Group',
      (t) => _search(t, '14_Filter-Search_Q2-Age-Group', _filters(langs: {'hi'}, ages: {'25-34'}, withAges: true)),
    );
  });

  group('16 Host Profile', () {
    testWidgets('Loading', (t) => _profile(t, '16_Host-Profile_Loading', load: const ProfileLoading()));
    testWidgets('Default', (t) => _profile(t, '16_Host-Profile_Default'));
    testWidgets('Scrolled-Pricing', (t) => _profile(t, '16_Host-Profile_Scrolled-Pricing', scroll: 360));
    testWidgets('Scrolled-Reviews', (t) => _profile(t, '16_Host-Profile_Scrolled-Reviews', scroll: 640));
    testWidgets(
      'Long-Bio',
      (t) => _profile(t, '16_Host-Profile_Long-Bio', load: ProfileReady(sampleProfile(longBio: true)), scroll: 200),
    );
    testWidgets(
      'No-Reviews',
      (t) => _profile(t, '16_Host-Profile_No-Reviews', load: ProfileReady(sampleProfile(reviews: false)), scroll: 560),
    );
    testWidgets(
      'Missing-Photos',
      (t) => _profile(t, '16_Host-Profile_Missing-Photos', load: ProfileReady(sampleProfile(photos: false))),
    );
    testWidgets(
      'Favorite-On',
      (t) => _profile(t, '16_Host-Profile_Favorite-On', load: ProfileReady(sampleProfile(favorite: true))),
    );
    testWidgets(
      'Host-Busy',
      (t) => _profile(t, '16_Host-Profile_Host-Busy', load: ProfileReady(sampleProfile(status: HostStatus.busy))),
    );
    testWidgets(
      'Host-Offline',
      (t) => _profile(t, '16_Host-Profile_Host-Offline', load: ProfileReady(sampleProfile(status: HostStatus.offline))),
    );
    testWidgets(
      'Video-Mode-Off',
      (t) =>
          _profile(t, '16_Host-Profile_Video-Mode-Off', load: ProfileReady(sampleProfile(video: false)), scroll: 360),
    );
    testWidgets(
      'Chat-Off-Toast',
      (t) => _profile(
        t,
        '16_Host-Profile_Chat-Off-Toast',
        load: ProfileReady(sampleProfile(chat: false)),
        toast: ProfileToast.chatOff,
      ),
    );
    testWidgets(
      'Low-Balance-Toast',
      (t) => _profile(t, '16_Host-Profile_Low-Balance-Toast', toast: ProfileToast.lowBalance),
    );
    testWidgets('Overflow-Sheet', (t) => _profile(t, '16_Host-Profile_Overflow-Sheet', overflow: true));
    testWidgets('Offline', (t) => _profile(t, '16_Host-Profile_Offline', online: false));
    testWidgets('Error', (t) => _profile(t, '16_Host-Profile_Error', load: const ProfileFailed()));
  });
}
