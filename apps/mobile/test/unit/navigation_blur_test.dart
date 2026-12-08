import 'dart:io';
import 'dart:ui' as ui;

import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/navigation/navigation_scroll_frame.dart';
import 'package:dilki_mobile/shared/widgets/navigation/top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

import '../support/frame_harness.dart';

final _top = find.byKey(const ValueKey('navigation-top-blur'));
final _bottom = find.byKey(const ValueKey('navigation-bottom-blur'));

Widget _page(ScrollController controller, {ShellTab? tab}) {
  final view = DilkiBackground(
    child: NavigationScrollFrame(
      controller: controller,
      header: const DilkiTopBar(largeTitle: 'Navigation'),
      body: NavigationScrollView(
        controller: controller,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 140),
        child: Column(
          children: [
            for (var i = 0; i < 16; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  height: 110,
                  decoration: BoxDecoration(
                    color: i.isEven ? Colors.blue : Colors.deepPurple,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Center(child: Text('Card $i')),
                ),
              ),
          ],
        ),
      ),
    ),
  );
  return Scaffold(
    resizeToAvoidBottomInset: false,
    body: tab == null ? view : AppShellView(tab: tab, unreadChats: 0, onTab: (_) {}, child: view),
  );
}

void main() {
  for (final tab in [ShellTab.explore, ShellTab.hostDashboard]) {
    testWidgets('${tab.name} keeps Home blur strengths and one fixed header/bar', (t) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await pumpFrame(t, _page(controller, tab: tab));
      final header = t.getRect(find.byType(DilkiTopBar));
      final bar = t.getRect(find.byType(DilkiBottomNav));
      expect(_top, findsNothing);
      expect(_bottom, findsOneWidget);
      expect(t.widget<BackdropFilter>(_bottom).filter, ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20));
      expect(t.getSize(_bottom).height, DilkiBottomNav.bottomGap(34) + DilkiBottomNav.barHeight / 2);
      controller.jumpTo(6);
      await t.pumpAndSettle();
      expect(_top, findsOneWidget);
      expect(t.widget<BackdropFilter>(_top).filter, ui.ImageFilter.blur(sigmaX: 6, sigmaY: 6));
      expect(t.getRect(_top).top, closeTo(41.2, .01));
      expect(t.getSize(_top).height, closeTo(61.8, .01));
      controller.jumpTo(180);
      await t.pumpAndSettle();
      expect(t.getRect(find.byType(DilkiTopBar)), header);
      expect(t.getRect(find.byType(DilkiBottomNav)), bar);
      expect(t.getRect(find.text('Card 0')).top, lessThan(header.bottom));
      final path = Platform.environment['NAVIGATION_PREVIEW'];
      if (path != null && tab == ShellTab.explore) {
        final frame = await captureFrame(t);
        await t.runAsync(() async => File(path).writeAsBytes(image.encodePng(frame)));
      }
      controller.jumpTo(0);
      await t.pumpAndSettle();
      expect(_top, findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('keyboard hides the bottom fade together with the tab bar', (t) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpFrame(t, _page(controller, tab: ShellTab.wallet), keyboard: 280);
    expect(find.byType(DilkiBottomNav), findsNothing);
    expect(_bottom, findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('Back-only pages receive top blur without introducing bottom navigation', (t) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pumpFrame(t, _page(controller));
    controller.jumpTo(80);
    await t.pumpAndSettle();
    expect(_top, findsOneWidget);
    expect(_bottom, findsNothing);
    expect(find.byType(DilkiBottomNav), findsNothing);
    final target = find.text('Card 9');
    await t.ensureVisible(target);
    await t.pumpAndSettle();
    expect(t.getRect(target).top, greaterThanOrEqualTo(t.getRect(find.byType(DilkiTopBar)).bottom));
  });
}
