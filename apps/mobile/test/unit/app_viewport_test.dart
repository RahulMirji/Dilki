import 'package:dilki_mobile/core/l10n_delegates.dart';
import 'package:dilki_mobile/core/theme/app_theme.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_controller.dart';
import 'package:dilki_mobile/features/host_ops/dashboard/dashboard_view.dart';
import 'package:dilki_mobile/features/host_ops/data/host_ops_repository.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/dialogs/dilki_dialog.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/inputs/selection_toolbar.dart';
import 'package:dilki_mobile/shared/widgets/layout/adaptive_scroll_body.dart';
import 'package:dilki_mobile/shared/widgets/layout/app_viewport.dart';
import 'package:dilki_mobile/shared/widgets/layout/center_state.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/sheets/dilki_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/frame_harness.dart';

void main() {
  Future<void> pump(WidgetTester t, Widget page, Size size, {double keyboard = 0, double textScale = 1}) async {
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1
      ..padding = FakeViewPadding(top: 47, bottom: keyboard == 0 ? 24 : 0)
      ..viewPadding = const FakeViewPadding(top: 47, bottom: 24)
      ..viewInsets = FakeViewPadding(bottom: keyboard);
    await loadAppFonts();
    await t.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, navigator) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: AppViewport(child: navigator!),
        ),
        home: page,
      ),
    );
    await t.pumpAndSettle();
  }

  for (final size in [const Size(448, 997), const Size(1024, 1366)]) {
    testWidgets('ScaffoldMessenger snackbars stay inside the scaled pane at $size', (t) async {
      addTearDown(t.view.reset);
      var pressed = false;
      await pump(
        t,
        Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Saved'),
                    action: SnackBarAction(label: 'Undo', onPressed: () => pressed = true),
                  ),
                ),
                child: const Text('Show'),
              ),
            ),
          ),
        ),
        size,
      );
      await t.tap(find.text('Show'));
      await t.pumpAndSettle();
      final rect = t.getRect(find.byType(SnackBar));
      final paneWidth = size.width.clamp(0.0, AppViewport.maxPaneWidth);
      final side = (size.width - paneWidth) / 2;
      expect(rect.left, greaterThanOrEqualTo(side - 0.1));
      expect(rect.right, lessThanOrEqualTo(side + paneWidth + 0.1));
      await t.tap(find.text('Undo'));
      expect(pressed, isTrue);
    });

    testWidgets('text selection toolbar stays aligned and tappable at $size', (t) async {
      addTearDown(t.view.reset);
      final controller = TextEditingController(text: 'Hello Dilki');
      addTearDown(controller.dispose);
      await pump(
        t,
        Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: TextField(controller: controller, contextMenuBuilder: buildSelectionToolbar),
            ),
          ),
        ),
        size,
      );
      await t.tap(find.byType(TextField));
      controller.selection = const TextSelection(baseOffset: 0, extentOffset: 5);
      final editable = t.state<EditableTextState>(find.byType(EditableText));
      expect(editable.showToolbar(), isTrue);
      await t.pumpAndSettle();
      final copy = find.text('Copy');
      expect(copy, findsOneWidget);
      final rect = t.getRect(copy);
      final paneWidth = size.width.clamp(0.0, AppViewport.maxPaneWidth);
      final side = (size.width - paneWidth) / 2;
      expect(rect.left, greaterThanOrEqualTo(side));
      expect(rect.right, lessThanOrEqualTo(side + paneWidth));
      await t.tap(copy);
      await t.pumpAndSettle();
      expect(find.text('Copy'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  for (final size in [
    const Size(320, 568),
    const Size(360, 740),
    const Size(390, 844),
    const Size(448, 997),
    const Size(600, 1024),
    const Size(1024, 1366),
    const Size(997, 448),
  ]) {
    testWidgets('all app coordinates, safe areas and hit targets match ${size.width} × ${size.height}', (t) async {
      addTearDown(t.view.reset);
      late MediaQueryData media;
      late Size constraints;
      var taps = 0;
      const target = ValueKey('touch');
      await pump(
        t,
        Builder(
          builder: (context) {
            media = MediaQuery.of(context);
            return LayoutBuilder(
              builder: (context, box) {
                constraints = box.biggest;
                return Scaffold(
                  body: SafeArea(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: GestureDetector(
                        key: target,
                        onTap: () => taps++,
                        behavior: HitTestBehavior.opaque,
                        child: const SizedBox(width: 48, height: 48),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        size,
      );
      expect(constraints.width, closeTo(media.size.width, 0.01));
      expect(constraints.height, closeTo(media.size.height, 0.01));
      expect(media.devicePixelRatio, inInclusiveRange(1, AppViewport.maxScale));
      final rect = t.getRect(find.byKey(target));
      expect(rect.width, greaterThanOrEqualTo(48));
      expect(rect.top, closeTo(47, 0.01));
      expect(rect.left, closeTo((size.width - size.width.clamp(0, AppViewport.maxPaneWidth)) / 2, 0.01));
      await t.tap(find.byKey(target));
      expect(taps, 1);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('keyboard insets scale with the pane and resizing preserves input and focus', (t) async {
    addTearDown(t.view.reset);
    final field = TextEditingController();
    final focus = FocusNode();
    addTearDown(field.dispose);
    addTearDown(focus.dispose);
    const action = ValueKey('keyboard-action');
    late MediaQueryData media;
    final page = Builder(
      builder: (context) {
        media = MediaQuery.of(context);
        return Scaffold(
          resizeToAvoidBottomInset: false,
          body: Padding(
            padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
            child: Column(
              children: [
                const Spacer(),
                TextField(controller: field, focusNode: focus),
                const SizedBox(key: action, height: 48, width: 100),
              ],
            ),
          ),
        );
      },
    );
    await pump(t, page, const Size(448, 997));
    await t.enterText(find.byType(TextField), 'Shreya');
    focus.requestFocus();
    await pump(t, page, const Size(448, 997), keyboard: 300);
    expect(media.viewInsets.bottom * media.devicePixelRatio, closeTo(300, 0.01));
    expect(t.getBottomLeft(find.byKey(action)).dy, closeTo(697, 0.01));
    await pump(t, page, const Size(997, 448));
    expect(field.text, 'Shreya');
    expect(focus.hasFocus, isTrue);
    expect(t.takeException(), isNull);
  });

  testWidgets('routes, sheets and dialogs inherit the same global viewport', (t) async {
    addTearDown(t.view.reset);
    final seen = <String, MediaQueryData>{};
    Widget probe(String label) => Builder(
      builder: (context) {
        seen[label] = MediaQuery.of(context);
        return SizedBox(height: 80, child: Text(label));
      },
    );
    late BuildContext home;
    await pump(
      t,
      Scaffold(
        body: Builder(
          builder: (context) {
            home = context;
            return probe('home');
          },
        ),
      ),
      const Size(448, 997),
      textScale: 1.3,
    );
    final route = Navigator.of(
      home,
    ).push<void>(MaterialPageRoute(builder: (context) => Scaffold(body: probe('route'))));
    await t.pumpAndSettle();
    Navigator.of(home).pop();
    await route;
    await t.pumpAndSettle();
    final sheet = showDilkiSheet<void>(home, builder: (context) => DilkiSheet(child: probe('sheet')));
    await t.pumpAndSettle();
    Navigator.of(home).pop();
    await sheet;
    await t.pumpAndSettle();
    final dialog = showDilkiDialog<void>(home, builder: (context) => Center(child: probe('dialog')));
    await t.pumpAndSettle();
    Navigator.of(home).pop();
    await dialog;
    await t.pumpAndSettle();
    expect(seen.keys, containsAll(['home', 'route', 'sheet', 'dialog']));
    for (final value in seen.values) {
      expect(value.size, seen['home']!.size);
      expect(value.devicePixelRatio, seen['home']!.devicePixelRatio);
      expect(value.textScaler.scale(16), closeTo(20.8, 0.01));
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('short content fills tall viewports; compact content scrolls without clipping', (t) async {
    addTearDown(t.view.reset);
    const first = ValueKey('first-section'), last = ValueKey('last-section');
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final page = Scaffold(
      body: SafeArea(
        child: AdaptiveScrollBody(
          controller: scroll,
          padding: const EdgeInsets.all(16),
          children: const [
            SizedBox(key: first, height: 100),
            SizedBox(height: 100),
            SizedBox(key: last, height: 100),
          ],
        ),
      ),
    );
    await pump(t, page, const Size(390, 1000));
    expect(t.getRect(find.byKey(first)).top, closeTo(63, 0.01));
    expect(t.getRect(find.byKey(last)).bottom, closeTo(960, 0.01));
    expect(scroll.position.maxScrollExtent, 0);
    await pump(t, page, const Size(568, 320));
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    await t.drag(find.byType(SingleChildScrollView), const Offset(0, -300));
    await t.pumpAndSettle();
    expect(t.getRect(find.byKey(last)).bottom, lessThanOrEqualTo(320));
    expect(t.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(390, 1000), const Size(448, 997), const Size(1024, 1366)]) {
    testWidgets('dashboard uses spare height and clears navigation at $size', (t) async {
      addTearDown(t.view.reset);
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pump(
        t,
        Scaffold(
          body: AppShellView(
            tab: ShellTab.hostDashboard,
            dashboardStyle: true,
            unreadChats: 0,
            onTab: (_) {},
            child: DashboardView(
              state: const DashboardLoaded(
                availability: HostAvailability(
                  online: false,
                  onCall: false,
                  voice: true,
                  video: true,
                  chat: false,
                  requirements: HostRequirements(languages: ['English'], termsAccepted: true),
                  autoOffline: null,
                ),
                stats: HostStats(diamonds: 0, callsCompleted: 0, talkSeconds: 0, missedCalls: 0, available: false),
                granted: {},
              ),
              name: 'Host',
              avatar: null,
              initial: 'H',
              deviceOnline: true,
              onAvatar: () {},
              onMaster: (_) {},
              onChannel: (_, _) {},
              onRetry: () {},
              scrollController: scroll,
            ),
          ),
        ),
        size,
      );
      if (scroll.position.maxScrollExtent > 0) {
        scroll.jumpTo(scroll.position.maxScrollExtent);
        await t.pumpAndSettle();
      }
      final metrics = find.descendant(of: find.byType(DashboardView), matching: find.byType(Wrap));
      final gap = t.getTopLeft(find.byType(DilkiBottomNav)).dy - t.getBottomLeft(metrics).dy;
      expect(gap, inInclusiveRange(14, 22), reason: 'spare space belongs between sections, not below the content');
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('long dialogs and status pages keep actions reachable on compact screens', (t) async {
    addTearDown(t.view.reset);
    var taps = 0;
    final action = DilkiButton(label: 'Continue', onPressed: () => taps++);
    await pump(
      t,
      DilkiDialog(title: 'Status', body: List.filled(40, 'Long translated content.').join(' '), actions: [action]),
      const Size(320, 568),
      textScale: 1.3,
    );
    await t.ensureVisible(find.text('Continue'));
    await t.tap(find.text('Continue'));
    expect(taps, 1);
    await pump(
      t,
      CenterState(
        glyph: LucideGlyph.info,
        title: 'Status',
        body: List.filled(15, 'Long translated content.').join(' '),
        actions: [action],
      ),
      const Size(320, 568),
      textScale: 1.3,
    );
    await t.tap(find.text('Continue'));
    expect(taps, 2);
    expect(t.takeException(), isNull);
  });
}
