@Tags(['parity'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/features/shell/app_shell_view.dart';
import 'package:frndu_mobile/features/shell/data/shell_repository.dart';
import 'package:frndu_mobile/features/shell/shell_controller.dart';
import 'package:frndu_mobile/features/shell/shell_tab.dart';
import 'package:frndu_mobile/features/shell/side_drawer_view.dart';
import 'package:frndu_mobile/shared/widgets/background/frndu_background.dart';

import '../support/frame_harness.dart';

// 00 App Shell (bottom bars) and 00.1 Side Drawer. Only the bar and the drawer belong to the
// shell; the tab content behind them belongs to other screens (13, 24, 25, 26, 27, 30, 32, 40)
// and is masked. The shell is drawn over the plain Cream background as a stand-in.

final _priya = MemoryImage(File('test/fixtures/photos/priya.jpg').readAsBytesSync());

const _user = ShellSummary(
  nickname: 'Aarav',
  publicId: '4821930',
  avatarUrl: null,
  diamondBalance: 1250,
  availableEarnings: null,
  isApprovedHost: false,
  unreadChats: 3,
);

const _host = ShellSummary(
  nickname: 'Priya',
  publicId: '4821930',
  avatarUrl: 'https://cdn.example/priya.jpg',
  diamondBalance: 0,
  availableEarnings: 12400,
  isApprovedHost: true,
  unreadChats: 3,
);

void _noop() {}

const _behind = FrnduBackground(child: SizedBox.expand());

/// Content of the tab root around the floating bar (another screen's), masked: above it, at
/// its sides, below it and in the corners its rounded ends leave open. The bar is an island
/// straight on the screen, with no band behind it.
const _around = [
  Rect.fromLTWH(0, 0, 390, 750),
  Rect.fromLTWH(0, 750, 16, 94),
  Rect.fromLTWH(374, 750, 16, 94),
  Rect.fromLTWH(16, 818, 358, 26),
  Rect.fromLTWH(16, 750, 34, 68),
  Rect.fromLTWH(340, 750, 34, 68),
];

Widget _bar(ShellTab tab, {int unread = 3, ShellTab? pressed}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: AppShellView(tab: tab, unreadChats: unread, pressed: pressed, onTab: (_) {}, child: _behind),
);

Widget _drawer({
  ShellSummary summary = _user,
  bool host = false,
  double progress = 1,
  bool copied = false,
  DrawerEntry? pressed,
  Map<DrawerEntry, String>? labels,
  ScrollController? scroll,
}) => Scaffold(
  resizeToAvoidBottomInset: false,
  body: Stack(
    fit: StackFit.expand,
    children: [
      _behind,
      SideDrawerView(
        state: ShellLoaded(summary),
        host: host,
        progress: progress,
        version: '1.0.0',
        avatarImage: host ? _priya : null,
        idCopied: copied,
        onEntry: (_) {},
        onProfile: _noop,
        onPill: _noop,
        onCopy: (_) {},
        onLogOut: _noop,
        onClose: _noop,
        onRetry: _noop,
        pressed: pressed,
        labels: labels,
        scrollController: scroll,
      ),
    ],
  ),
);

/// The screen behind the scrim (13 or 24, another screen's content), right of the panel.
Rect _behindScrim(double progress) => Rect.fromLTRB(292 * progress, 0, 390, 844);

Future<void> _expect(
  WidgetTester t,
  String frame,
  Widget w,
  List<Rect> masks, {
  double keyboard = 0,
  double maxDifferingPct = parityMaxDifferingPct,
}) async {
  await pumpFrame(t, w, keyboard: keyboard);
  await expectParity(t, frame, masks: masks, maxDifferingPct: maxDifferingPct);
}

void main() {
  group('00 App Shell', () {
    for (final (tab, name) in [
      (ShellTab.explore, 'User-Tab-Explore'),
      (ShellTab.messages, 'User-Tab-Messages'),
      (ShellTab.wallet, 'User-Tab-Wallet'),
      (ShellTab.profile, 'User-Tab-Profile'),
      (ShellTab.hostDashboard, 'Host-Tab-Dashboard'),
      (ShellTab.hostMessages, 'Host-Tab-Messages'),
      (ShellTab.hostLeaderboard, 'Host-Tab-Leaderboard'),
      (ShellTab.hostEarnings, 'Host-Tab-Earnings'),
      (ShellTab.hostProfile, 'Host-Tab-Profile'),
    ]) {
      testWidgets(name, (t) => _expect(t, '00_App-Shell_$name', _bar(tab), _around));
    }
    for (final (n, name) in [(0, 'Badge-0'), (7, 'Badge-1-Digit'), (24, 'Badge-2-Digits'), (140, 'Badge-99-Plus')]) {
      // A badge of 2+ characters is sized by the generator's width table (`tw()`): see the
      // 00 Badge exception in test/parity/README.md.
      testWidgets(
        name,
        (t) => _expect(
          t,
          '00_App-Shell_$name',
          _bar(ShellTab.explore, unread: n),
          _around,
          maxDifferingPct: n > 9 ? 1.25 : parityMaxDifferingPct,
        ),
      );
    }
    testWidgets(
      'Tab-Pressed',
      (t) => _expect(t, '00_App-Shell_Tab-Pressed', _bar(ShellTab.explore, pressed: ShellTab.messages), _around),
    );
    // The bar is hidden while the keyboard is open. The header and input above the keyboard
    // are 27's content and the drawn keyboard is the OS's: both masked (the bar's absence is
    // asserted here and in test/unit/shell_test.dart).
    testWidgets('Keyboard-Bar-Hidden', (t) async {
      await _expect(t, '00_App-Shell_Keyboard-Bar-Hidden', _bar(ShellTab.messages), [
        const Rect.fromLTWH(0, 50, 390, 50), // 27's tab header
        const Rect.fromLTWH(0, 120, 390, 25), // the frame's spec note (not app UI)
        const Rect.fromLTWH(0, 440, 390, 80), // 27's message input
        keyboardMask,
      ], keyboard: 291);
      expect(find.byType(AppShellView), findsOneWidget);
      expect(find.textContaining('Explore'), findsNothing);
    });
  });

  group('00.1 Side Drawer', () {
    testWidgets('Opening', (t) => _expect(t, '00.1_Side-Drawer_Opening', _drawer(progress: 0.5), [_behindScrim(0.5)]));
    testWidgets('Open-User', (t) => _expect(t, '00.1_Side-Drawer_Open-User', _drawer(), [_behindScrim(1)]));
    testWidgets(
      'Open-Scrolled',
      (t) => _expect(t, '00.1_Side-Drawer_Open-Scrolled', _drawer(scroll: ScrollController(initialScrollOffset: 150)), [
        _behindScrim(1),
      ]),
    );
    testWidgets(
      'Row-Pressed',
      (t) => _expect(t, '00.1_Side-Drawer_Row-Pressed', _drawer(pressed: DrawerEntry.recharge), [_behindScrim(1)]),
    );
    testWidgets('ID-Copied', (t) => _expect(t, '00.1_Side-Drawer_ID-Copied', _drawer(copied: true), [_behindScrim(1)]));
    testWidgets(
      'Long-Nickname',
      (t) => _expect(
        t,
        '00.1_Side-Drawer_Long-Nickname',
        _drawer(
          summary: const ShellSummary(
            nickname: 'Aarav_the_storyteller_22',
            publicId: '4821930',
            avatarUrl: null,
            diamondBalance: 1250,
            availableEarnings: null,
            isApprovedHost: false,
            unreadChats: 3,
          ),
        ),
        [_behindScrim(1)],
      ),
    );
    testWidgets(
      'Approved-Host-User-Drawer',
      (t) => _expect(
        t,
        '00.1_Side-Drawer_Approved-Host-User-Drawer',
        _drawer(
          summary: const ShellSummary(
            nickname: 'Aarav',
            publicId: '4821930',
            avatarUrl: null,
            diamondBalance: 1250,
            availableEarnings: 12400,
            isApprovedHost: true,
            unreadChats: 3,
          ),
        ),
        [_behindScrim(1)],
      ),
    );
    // The frame translates five labels only, so they are passed in instead of the hi locale.
    testWidgets(
      'Hindi-Labels',
      (t) => _expect(
        t,
        '00.1_Side-Drawer_Hindi-Labels',
        _drawer(
          labels: const {
            DrawerEntry.profileSettings: 'प्रोफ़ाइल और सेटिंग्स',
            DrawerEntry.recharge: 'डायमंड रिचार्ज करें',
            DrawerEntry.transactions: 'लेन-देन का इतिहास',
            DrawerEntry.blocked: 'ब्लॉक किए गए उपयोगकर्ता',
            DrawerEntry.safety: 'सुरक्षा केंद्र',
          },
        ),
        [_behindScrim(1)],
      ),
    );
    testWidgets(
      'Open-Host',
      (t) => _expect(t, '00.1_Side-Drawer_Open-Host', _drawer(summary: _host, host: true), [_behindScrim(1)]),
    );
    testWidgets(
      'Closing',
      (t) => _expect(t, '00.1_Side-Drawer_Closing', _drawer(progress: 72 / 292), [_behindScrim(72 / 292)]),
    );
  });
}
