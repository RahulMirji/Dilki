import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/shared/widgets/buttons/frndu_button.dart';
import 'package:frndu_mobile/shared/widgets/inputs/otp_field.dart';

/// Review M-02 / M-03: the shared controls expose their actions to screen readers.
void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('FrnduButton is a button with a tap action', (t) async {
    final handle = t.ensureSemantics();
    var taps = 0;
    await t.pumpWidget(host(FrnduButton(label: 'Verify', onPressed: () => taps++)));
    expect(
      t.getSemantics(find.byType(FrnduButton)),
      matchesSemantics(isButton: true, hasTapAction: true, hasEnabledState: true, isEnabled: true, label: 'Verify'),
    );
    await expectLater(t, meetsGuideline(androidTapTargetGuideline));
    await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('disabled FrnduButton has no tap action', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(host(const FrnduButton(label: 'Verify', onPressed: null)));
    expect(
      t.getSemantics(find.byType(FrnduButton)),
      matchesSemantics(isButton: true, hasEnabledState: true, isEnabled: false, label: 'Verify'),
    );
    handle.dispose();
  });

  testWidgets('OtpField is a focusable text field for screen readers', (t) async {
    final handle = t.ensureSemantics();
    final controller = TextEditingController();
    final focus = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focus.dispose);
    await t.pumpWidget(host(OtpField(length: 6, controller: controller, focusNode: focus, semanticLabel: 'Code')));
    expect(find.bySemanticsLabel('Code'), findsOneWidget);
    final node = t.getSemantics(find.byType(TextField));
    expect(node.getSemanticsData().flagsCollection.isTextField, isTrue);
    handle.dispose();
  });
}
