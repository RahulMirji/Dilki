import 'package:dilki_mobile/features/calls/in_call/call_balance_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('five, three and one minute warnings occur once each', () {
    final reminders = CallBalanceReminders();
    expect(reminders.next(301), isNull);
    expect(reminders.next(300), 300);
    expect(reminders.next(299), isNull);
    expect(reminders.next(180), 180);
    expect(reminders.next(60), 60);
    expect(reminders.next(59), isNull);
    expect(reminders.next(0), isNull);
  });

  test('short starts and delayed snapshots show only the most urgent reminder', () {
    final reminders = CallBalanceReminders();
    expect(reminders.next(35), 60);
    expect(reminders.next(300), isNull);
    expect(reminders.next(180), isNull);
    expect(reminders.next(35), isNull);
    expect(CallBalanceReminders().next(240), 300);
    expect(CallBalanceReminders().next(120), 180);
  });

  test('a recharge does not replay earlier warnings within the same call', () {
    final reminders = CallBalanceReminders();
    expect(reminders.next(300), 300);
    expect(reminders.next(900), isNull);
    expect(reminders.next(300), isNull);
    expect(reminders.next(180), 180);
    expect(CallBalanceReminders().next(300), 300);
  });
}
