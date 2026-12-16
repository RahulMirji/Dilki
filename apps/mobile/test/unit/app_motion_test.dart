import 'package:dilki_mobile/features/calls/widgets/call_design.dart';
import 'package:dilki_mobile/shared/motion/app_motion.dart';
import 'package:dilki_mobile/shared/motion/recovery_list.dart';
import 'package:dilki_mobile/shared/motion/sort_motion.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {bool reduced = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(size: const Size(390, 844), disableAnimations: reduced),
    child: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 300, child: child),
      ),
    ),
  ),
);

void main() {
  testWidgets('active call actions remain immediate while icons reverse and disabled controls stay disabled', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    var muted = 0, ended = 0;
    Widget controls(bool selected, {bool enabled = true}) => _app(
      CallControls(
        actions: [
          CallControlAction(
            glyph: selected ? LucideGlyph.micOff : LucideGlyph.mic,
            label: selected ? 'Unmute' : 'Mute',
            selected: selected,
            onPressed: enabled ? () => muted++ : null,
          ),
          CallControlAction(glyph: LucideGlyph.phone, label: 'End', destructive: true, onPressed: () => ended++),
        ],
      ),
    );
    await t.pumpWidget(controls(false));
    await t.tap(find.bySemanticsLabel('Mute'));
    expect(muted, 1);
    await t.pumpWidget(controls(true));
    await t.pump(const Duration(milliseconds: 50));
    await t.tap(find.bySemanticsLabel('End'));
    expect(ended, 1);
    await t.pumpWidget(controls(false));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Mute'), findsOneWidget);
    await t.pumpWidget(controls(true, enabled: false));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Unmute'));
    expect(muted, 1);
    expect(t.takeException(), isNull);
    semantics.dispose();
  });
  testWidgets('press scales paint, retains the hit box, cancels on scroll and fires once on release', (t) async {
    var calls = 0;
    await t.pumpWidget(_app(DilkiButton(label: 'Action', onPressed: () => calls++)));
    final button = find.byType(DilkiButton);
    final bounds = t.getRect(button);
    double scale() => t
        .widget<Transform>(find.descendant(of: find.byType(PressFeedback), matching: find.byType(Transform)).first)
        .transform
        .entry(0, 0);
    final gesture = await t.startGesture(t.getCenter(button));
    await t.pump();
    await t.pump(const Duration(milliseconds: 80));
    expect(scale(), lessThan(1));
    expect(t.getRect(button), bounds);
    expect(calls, 0);
    await gesture.moveBy(const Offset(0, 50));
    await t.pump();
    await t.pump(const Duration(milliseconds: 180));
    expect(scale(), 1);
    await gesture.up();
    await t.pumpAndSettle();
    expect(calls, 0);
    await t.tap(button);
    expect(calls, 1);
    await t.pumpAndSettle();
    expect(t.getRect(button), bounds);
  });

  testWidgets('counter starts canonical, retargets from current digits and exposes only the final value to semantics', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    Widget count(int value, {String scope = 'A', bool reduced = false}) => _app(
      CountedValue(value: value, scope: scope, format: (v) => '$v', builder: Text.new),
      reduced: reduced,
    );
    await t.pumpWidget(count(100));
    expect(find.text('100'), findsOneWidget);
    await t.pumpWidget(count(500));
    await t.pump(const Duration(milliseconds: 80));
    final halfway = t.widget<Text>(find.byType(Text).first).data!;
    expect(int.parse(halfway), inExclusiveRange(100, 500));
    await t.pumpWidget(count(50));
    expect(find.text(halfway), findsOneWidget);
    expect(find.bySemanticsLabel('50'), findsOneWidget);
    await t.pumpAndSettle();
    expect(find.text('50'), findsOneWidget);
    await t.pumpWidget(count(900, scope: 'B'));
    expect(find.text('900'), findsOneWidget);
    await t.pumpWidget(count(12, scope: 'B', reduced: true));
    expect(find.text('12'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('in-place content grows from its upper edge and reverses before completion', (t) async {
    Widget card(double height, {bool reduced = false}) => _app(
      InPlaceSize(
        child: SizedBox(key: const Key('content'), height: height, width: 200),
      ),
      reduced: reduced,
    );
    await t.pumpWidget(card(80));
    final origin = t.getTopLeft(find.byType(InPlaceSize));
    await t.pumpWidget(card(200));
    await t.pump(const Duration(milliseconds: 80));
    final height = t.getSize(find.byType(InPlaceSize)).height;
    expect(height, inExclusiveRange(80, 200));
    await t.pumpWidget(card(60));
    expect(t.getSize(find.byType(InPlaceSize)).height, closeTo(height, .01));
    expect(t.getTopLeft(find.byType(InPlaceSize)), origin);
    await t.pumpAndSettle();
    expect(t.getSize(find.byType(InPlaceSize)).height, 60);
    await t.pumpWidget(card(180, reduced: true));
    expect(t.getSize(find.byType(InPlaceSize)).height, 180);
    expect(t.takeException(), isNull);
  });

  testWidgets('sorting keeps variable-height rows continuous on rapid reversal and hit tests their painted positions', (
    t,
  ) async {
    final tapped = <String>[];
    Widget rows(List<String> ids, {bool reduced = false}) => _app(
      SortMotion(
        children: [
          for (final id in ids)
            GestureDetector(
              key: ValueKey(id),
              onTap: () => tapped.add(id),
              child: Container(
                height: id == 'b' ? 90 : 50,
                color: id == 'a' ? Colors.blue : Colors.red,
                child: Text(id),
              ),
            ),
        ],
      ),
      reduced: reduced,
    );
    await t.pumpWidget(rows(['a', 'b', 'c']));
    final start = t.getTopLeft(find.byKey(const ValueKey('a')));
    await t.pumpWidget(rows(['c', 'b', 'a']));
    expect(t.getTopLeft(find.byKey(const ValueKey('a'))), start);
    await t.pump(const Duration(milliseconds: 120));
    final middle = t.getTopLeft(find.byKey(const ValueKey('a')));
    expect(middle.dy, greaterThan(start.dy));
    await t.tapAt(t.getCenter(find.byKey(const ValueKey('a'))));
    expect(tapped, ['a']);
    await t.pumpWidget(rows(['a', 'b', 'c']));
    expect(t.getTopLeft(find.byKey(const ValueKey('a'))).dy, closeTo(middle.dy, .01));
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byKey(const ValueKey('a'))), start);
    await t.pumpWidget(rows(['c', 'b', 'a'], reduced: true));
    expect(t.getTopLeft(find.byKey(const ValueKey('c'))), start);
    expect(t.takeException(), isNull);
  });

  testWidgets(
    'exit is noninteractive and a restored row returns to its original slot, including after exit completes',
    (t) async {
      var taps = 0;
      Widget rows(List<String> ids) => _app(
        RecoveryList(
          children: [
            for (final id in ids)
              GestureDetector(
                key: ValueKey(id),
                onTap: () => taps++,
                child: SizedBox(height: 60, width: 300, child: Text(id)),
              ),
          ],
          builder: (rows) => Column(children: rows),
        ),
      );
      await t.pumpWidget(rows(['a', 'b', 'c']));
      final slot = t.getTopLeft(find.byKey(const ValueKey('b')));
      await t.pumpWidget(rows(['a', 'c']));
      await t.tapAt(slot + const Offset(20, 20));
      expect(taps, 0);
      await t.pump(const Duration(milliseconds: 70));
      await t.pumpWidget(rows(['a', 'b', 'c']));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.byKey(const ValueKey('b'))), slot);
      await t.pumpWidget(rows(['a', 'c']));
      await t.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('b')), findsNothing);
      await t.pumpWidget(rows(['a', 'b', 'c']));
      await t.pumpAndSettle();
      expect(t.getTopLeft(find.byKey(const ValueKey('b'))), slot);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('offscreen removals expire without building all rows', (t) async {
    var retained = 0;
    Widget rows(int count) => _app(
      RecoveryList(
        children: [for (var i = 0; i < count; i++) SizedBox(key: ValueKey(i), height: 70, child: Text('row $i'))],
        builder: (rows) {
          retained = rows.length;
          return ListView(children: rows);
        },
      ),
    );
    await t.pumpWidget(rows(100));
    expect(find.text('row 99'), findsNothing);
    await t.pumpWidget(rows(99));
    expect(retained, 100);
    await t.pump(const Duration(milliseconds: 200));
    expect(retained, 99);
    expect(find.text('row 99'), findsNothing);
  });

  for (final label in ['More', 'और', 'ಇನ್ನಷ್ಟು', 'மேலும்', 'మరిన్ని']) {
    testWidgets('secondary action reveals $label, stays anchored and remains usable with large text', (t) async {
      var calls = 0;
      await t.pumpWidget(
        _app(
          MediaQuery(
            data: const MediaQueryData(size: Size(320, 568), textScaler: TextScaler.linear(1.6)),
            child: Align(
              alignment: Alignment.topRight,
              child: RevealAction(
                label: label,
                icon: const Icon(Icons.more_vert),
                onTap: () => calls++,
                decoration: BoxDecoration(color: Colors.blue, borderRadius: BorderRadius.circular(24)),
                labelStyle: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ),
      );
      final action = find.byType(RevealAction);
      final right = t.getRect(action).right;
      final gesture = await t.startGesture(t.getCenter(action));
      await t.pump(const Duration(milliseconds: 600));
      await t.pumpAndSettle();
      expect(find.text(label), findsOneWidget);
      expect(t.getRect(action).right, right);
      expect(calls, 0);
      await gesture.up();
      await t.pump(const Duration(milliseconds: 1400));
      await t.pumpAndSettle();
      expect(find.text(label), findsNothing);
      await t.tap(action);
      expect(calls, 1);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
