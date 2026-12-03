import 'dart:io';
import 'dart:ui' show Tristate;

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

class _NavTestBinding extends AutomatedTestWidgetsFlutterBinding {
  @override
  bool get disableShadows => false;
}

const _labels = {
  ShellTab.explore: 'Explore',
  ShellTab.messages: 'Messages',
  ShellTab.wallet: 'Wallet',
  ShellTab.profile: 'Profile',
  ShellTab.hostDashboard: 'Dashboard',
  ShellTab.hostMessages: 'Messages',
  ShellTab.hostLeaderboard: 'Leaderboard',
  ShellTab.hostEarnings: 'Earnings',
  ShellTab.hostProfile: 'Profile',
};

List<BottomNavItem> _items(List<ShellTab> tabs, {bool badge = false}) => [
  for (final tab in tabs)
    BottomNavItem(
      label: _labels[tab]!,
      glyph: tab.glyph,
      badge: badge && tab.isMessages ? '99+' : null,
      semanticsLabel: badge && tab.isMessages ? 'Messages, 140 unread messages' : null,
    ),
];

void main() {
  _NavTestBinding();

  testWidgets('host tab changes keep capsule and icon positions stable', (tester) async {
    List<Rect>? first;
    for (final tab in ShellTab.hostTabs) {
      await pumpFrame(
        tester,
        Scaffold(
          body: AppShellView(
            tab: tab,
            unreadChats: 0,
            onTab: (_) {},
            dashboardStyle: tab == ShellTab.hostDashboard || tab == ShellTab.hostProfile,
            child: const SizedBox.expand(),
          ),
        ),
      );
      final positions = [
        for (final label in ['Dashboard', 'Messages', 'Leaderboard', 'Earnings', 'Profile'])
          tester.getRect(find.byTooltip(label)),
      ];
      first ??= positions;
      expect(positions, first);
    }
  });

  for (final width in [320.0, 390.0, 448.0]) {
    for (final host in [false, true]) {
      testWidgets('${host ? 'host' : 'user'} icon navigation remains accessible at width $width', (tester) async {
        final semantics = tester.ensureSemantics();
        try {
          final tabs = host ? ShellTab.hostTabs : ShellTab.userTabs;
          int? tapped;
          await pumpFrame(
            tester,
            Scaffold(
              body: DilkiBackground(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: DilkiBottomNav(
                    dashboardStyle: host,
                    items: _items(tabs, badge: true),
                    active: 0,
                    onTap: (index) => tapped = index,
                  ),
                ),
              ),
            ),
            size: Size(width, 844),
          );

          expect(find.text('Wallet'), findsNothing);
          for (var index = 0; index < tabs.length; index++) {
            final tab = tabs[index];
            final target = find.byTooltip(_labels[tab]!);
            final bounds = tester.getRect(target);
            expect(bounds.width, greaterThanOrEqualTo(48));
            expect(bounds.height, DilkiBottomNav.barHeight);
            final node = tester.getSemantics(target);
            expect(node.label, tab.isMessages ? 'Messages, 140 unread messages' : _labels[tab]);
            expect(node.flagsCollection.isButton, isTrue);
            expect(node.flagsCollection.isSelected, index == 0 ? Tristate.isTrue : Tristate.isFalse);
            await tester.tap(target);
            expect(tapped, index);
          }
          final message = tester.getRect(find.byTooltip('Messages'));
          final badge = tester.getRect(find.text('99+'));
          expect(message.contains(badge.topLeft), isTrue);
          expect(message.contains(badge.bottomRight), isTrue);
          expect(tester.takeException(), isNull);
        } finally {
          semantics.dispose();
        }
      });
    }
  }

  testWidgets('long press names an icon without navigating', (tester) async {
    int? tapped;
    await pumpFrame(
      tester,
      Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: DilkiBottomNav(items: _items(ShellTab.userTabs), active: 0, onTap: (index) => tapped = index),
        ),
      ),
    );
    await tester.longPress(find.byTooltip('Wallet'));
    await tester.pumpAndSettle();
    expect(find.text('Wallet'), findsOneWidget);
    expect(tapped, isNull);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets('selection settles correctly with reduced motion $reduceMotion', (tester) async {
      var active = 0;
      await pumpFrame(
        tester,
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: StatefulBuilder(
              builder: (context, setState) => DilkiBottomNav(
                items: _items(ShellTab.userTabs),
                active: active,
                onTap: (index) => setState(() => active = index),
              ),
            ),
          ),
        ),
        reduceMotion: reduceMotion,
      );
      await tester.tap(find.byTooltip('Wallet'));
      await tester.pumpAndSettle();
      Color color(String label) => tester
          .widget<LucideIcon>(find.descendant(of: find.byTooltip(label), matching: find.byType(LucideIcon)))
          .color;
      expect(color('Wallet'), AppColors.blue);
      expect(color('Explore'), AppColors.slate);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('renders both approved glass navigation variants', (tester) async {
    await pumpFrame(
      tester,
      Scaffold(
        body: DilkiBackground(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final host in [false, true]) ...[
                Text(
                  host ? 'Host navigation' : 'User navigation',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: AppColors.navy),
                ),
                const SizedBox(height: 14),
                DilkiBottomNav(items: _items(host ? ShellTab.hostTabs : ShellTab.userTabs), active: 0, onTap: (_) {}),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
      ),
      size: const Size(390, 340),
      deviceInsets: false,
    );
    expect(tester.takeException(), isNull);
    final userMessages = tester.getCenter(find.byTooltip('Messages').first);
    final userWallet = tester.getCenter(find.byTooltip('Wallet'));
    final hostMessages = tester.getCenter(find.byTooltip('Messages').last);
    final hostLeaderboard = tester.getCenter(find.byTooltip('Leaderboard'));
    expect(userWallet.dx - userMessages.dx, closeTo(hostLeaderboard.dx - hostMessages.dx, 0.01));
    final userExplore = tester.getCenter(find.byTooltip('Explore'));
    final userProfile = tester.getCenter(find.byTooltip('Profile').first);
    expect((userExplore.dx + userProfile.dx) / 2, 195);
    if (const bool.fromEnvironment('WRITE_NAV_PREVIEWS')) {
      final screenshot = await captureFrame(tester);
      final output = File('build/previews/liquid-glass-navbars.png');
      output.parent.createSync(recursive: true);
      output.writeAsBytesSync(image.encodePng(screenshot));
    }
  });
}
