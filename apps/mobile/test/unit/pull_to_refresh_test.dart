import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/shared/widgets/layout/pull_to_refresh.dart';

void main() {
  Future<int Function()> pump(WidgetTester t) async {
    var refreshes = 0;
    await t.pumpWidget(
      MaterialApp(
        home: PullToRefreshListener(
          onRefresh: () async => refreshes++,
          child: ListView(
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            children: [for (var i = 0; i < 5; i++) SizedBox(height: 80, child: Text('row $i'))],
          ),
        ),
      ),
    );
    return () => refreshes;
  }

  Future<void> pull(WidgetTester t, {double by = 360}) async {
    final g = await t.startGesture(t.getCenter(find.text('row 0')));
    for (var moved = 0.0; moved < by; moved += 12) {
      await g.moveBy(const Offset(0, 12));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pumpAndSettle();
  }

  testWidgets('one pull refreshes once (it was once per drag frame, 17 for this pull)', (t) async {
    final refreshes = await pump(t);
    await pull(t);
    expect(refreshes(), 1);
  });

  testWidgets('the next pull refreshes again; a short one does not', (t) async {
    final refreshes = await pump(t);
    await pull(t);
    await pull(t);
    expect(refreshes(), 2);
    await pull(t, by: 36);
    expect(refreshes(), 2);
  });
}
