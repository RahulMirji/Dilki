import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frndu_mobile/core/theme/app_colors.dart';
import 'package:frndu_mobile/features/settings/about/about_controller.dart';
import 'package:frndu_mobile/features/settings/about/about_view.dart';
import 'package:frndu_mobile/features/settings/about/data/app_info_repository.dart';
import 'package:frndu_mobile/features/settings/help/data/help_repository.dart';
import 'package:frndu_mobile/features/settings/help/help_controller.dart';
import 'package:frndu_mobile/features/settings/help/help_view.dart';
import 'package:frndu_mobile/features/settings/notifications/data/notification_prefs_repository.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_controller.dart';
import 'package:frndu_mobile/features/settings/notifications/notification_prefs_view.dart';
import 'package:frndu_mobile/features/settings/notifications/quiet_hours_sheet.dart';

import '../support/frame_harness.dart';

// ------------------------------------------------------------------ 60 Notification Preferences

NotifCategory _c(NotifCategoryKey key, bool on, [NotifLock? lock]) => NotifCategory(key: key, enabled: on, lock: lock);

NotificationPrefs _userPrefs({bool presence = true}) => NotificationPrefs(
  groups: [
    NotifGroup(kind: NotifGroupKind.favouriteHosts, categories: [_c(NotifCategoryKey.presence, presence)]),
    NotifGroup(
      kind: NotifGroupKind.other,
      categories: [
        _c(NotifCategoryKey.chatMessages, true),
        _c(NotifCategoryKey.offers, false),
        _c(NotifCategoryKey.payments, true),
        _c(NotifCategoryKey.accountSafety, true, NotifLock.security),
      ],
    ),
  ],
  presenceFrequency: PresenceFrequency.all,
  quietHours: const QuietHours(from: '22:00', to: '08:00'),
);

final _hostPrefs = NotificationPrefs(
  groups: [
    NotifGroup(
      kind: NotifGroupKind.hostAlerts,
      categories: [
        _c(NotifCategoryKey.incomingCalls, true, NotifLock.online),
        _c(NotifCategoryKey.chatMessages, true),
        _c(NotifCategoryKey.chatRequests, true),
        _c(NotifCategoryKey.payoutsKyc, true, NotifLock.security),
      ],
    ),
    NotifGroup(
      kind: NotifGroupKind.other,
      categories: [_c(NotifCategoryKey.offers, false), _c(NotifCategoryKey.accountSafety, true, NotifLock.security)],
    ),
  ],
  presenceFrequency: null,
  quietHours: const QuietHours(from: '22:00', to: '08:00'),
);

Widget _notif(NotificationPrefs prefs, {bool osOff = false, String? toast}) => NotificationPrefsView(
  state: NotifPrefsLoaded(prefs: prefs),
  osNotificationsOff: osOff,
  online: true,
  toast: toast,
  onBack: () {},
  onOpenSettings: () {},
  onToggle: (_, _) {},
  onFrequency: (_) {},
  onQuietHours: () {},
  onRetry: () {},
);

Future<void> _frame(WidgetTester t, String frame, Widget body, {List<Rect> masks = const []}) async {
  await pumpFrame(t, Scaffold(resizeToAvoidBottomInset: false, body: body));
  await expectParity(t, frame, masks: masks);
}

// ------------------------------------------------------------------ 63 About & App Info

const _info = AppInfo(
  latestVersion: '1.0.0',
  companyName: 'Frndu Technologies Pvt Ltd',
  grievanceEmail: 'grievance@frndu.app',
  supportEmail: 'support@frndu.app',
  legal: [
    LegalLink(type: 'terms', title: 'Terms of Service'),
    LegalLink(type: 'privacy', title: 'Privacy Policy'),
    LegalLink(type: 'community_guidelines', title: 'Community Guidelines'),
    LegalLink(type: 'refund', title: 'Refund Policy'),
  ],
  licencesUrl: 'https://frndu.app/legal/open-source',
);

Widget _about(UpdateCheck update, {String? toast, ScrollController? scroll}) => AboutView(
  state: AboutLoaded(info: _info, update: update),
  version: '1.0.0',
  buildNumber: '112',
  canRate: true,
  toast: toast,
  onBack: () {},
  onCheckUpdate: () {},
  onUpdate: () {},
  onLegal: (_) {},
  onLicences: () {},
  onRate: () {},
  onCopyDiagnostic: () {},
  onRetry: () {},
  scrollController: scroll,
);

// ------------------------------------------------------------------ 65 Help Center

const _cats = [
  HelpCategory(id: 'account', title: 'Account & Login', icon: HelpIcon.user),
  HelpCategory(id: 'calls', title: 'Calls & Billing', icon: HelpIcon.phone),
  HelpCategory(id: 'wallet', title: 'Wallet & Payments', icon: HelpIcon.wallet),
  HelpCategory(id: 'host', title: 'Host Verification & Payouts', icon: HelpIcon.badgeCheck),
  HelpCategory(id: 'safety', title: 'Safety & Reporting', icon: HelpIcon.shieldCheck),
  HelpCategory(id: 'chat', title: 'Chat', icon: HelpIcon.messageCircle),
];

const _faq = [
  HelpArticle(
    id: 'HA-101',
    categoryId: 'calls',
    question: 'How am I charged for a call?',
    answer:
        'The first minute is charged when the call connects. After that, each new minute is charged at the start of '
        'the minute. If the call never connects, the first minute is refunded automatically.',
  ),
  HelpArticle(
    id: 'HA-102',
    categoryId: 'calls',
    question: 'What happens if my balance runs out?',
    answer:
        'You get a warning when you have about 2 minutes left. If your balance reaches zero, you have 15 seconds to '
        'add diamonds before the call ends.',
  ),
  HelpArticle(
    id: 'HA-103',
    categoryId: 'calls',
    question: 'Why did my call drop?',
    answer:
        'Calls end if the connection is lost for more than 10 seconds. You are only charged for minutes that started.',
  ),
  HelpArticle(
    id: 'HA-104',
    categoryId: 'calls',
    question: 'Can I get a refund?',
    answer: 'See the Refund Policy. Payments that fail are returned automatically in 5 to 7 business days.',
  ),
];

Future<void> _help(WidgetTester t, String frame, HelpState state, {String query = '', String? toast}) async {
  final controller = TextEditingController(text: query);
  final focus = FocusNode();
  addTearDown(controller.dispose);
  addTearDown(focus.dispose);
  await pumpFrame(
    t,
    Scaffold(
      resizeToAvoidBottomInset: false,
      body: HelpView(
        state: state,
        searchController: controller,
        searchFocus: focus,
        toast: toast,
        onBack: () {},
        onSearch: (_) {},
        onCategory: (_) {},
        onToggle: (_) {},
        onFeedback: (_, _) {},
        onRetry: () {},
        onContact: () {},
      ),
    ),
  );
  if (query.isNotEmpty) {
    await t.showKeyboard(find.byType(EditableText));
    // The caret of the frames is drawn while the field has focus, without blinking off.
    await t.pump();
  }
  await expectParity(t, frame);
}

const _faqTop = [_faq0, _faq1, _faq2];
const _faq0 = HelpArticle(id: 'HA-101', categoryId: 'calls', question: 'How am I charged for a call?', answer: 'a');
const _faq1 = HelpArticle(
  id: 'HA-102',
  categoryId: 'calls',
  question: 'What happens if my balance runs out?',
  answer: 'a',
);
const _faq2 = HelpArticle(id: 'HA-103', categoryId: 'calls', question: 'Why did my call drop?', answer: 'a');

void main() {
  group('60 Notification Preferences parity', () {
    testWidgets('Default', (t) => _frame(t, '60_Notification-Preferences_Default', _notif(_userPrefs())));
    testWidgets(
      'Presence-Off',
      (t) => _frame(t, '60_Notification-Preferences_Presence-Off', _notif(_userPrefs(presence: false))),
    );
    testWidgets(
      'OS-Notifications-Off',
      (t) => _frame(t, '60_Notification-Preferences_OS-Notifications-Off', _notif(_userPrefs(), osOff: true)),
    );
    testWidgets('Host', (t) => _frame(t, '60_Notification-Preferences_Host', _notif(_hostPrefs)));
    testWidgets(
      'Save-Failed-Toast',
      (t) => _frame(
        t,
        '60_Notification-Preferences_Save-Failed-Toast',
        _notif(_userPrefs(), toast: "Couldn't save. Try again."),
      ),
    );
    testWidgets(
      'Quiet-Hours-Sheet',
      (t) => _frame(
        t,
        '60_Notification-Preferences_Quiet-Hours-Sheet',
        Stack(
          fit: StackFit.expand,
          children: [
            _notif(_userPrefs()),
            ColoredBox(color: AppColors.scrim),
            Align(
              alignment: Alignment.bottomCenter,
              child: QuietHoursSheet(
                initial: const QuietHours(from: '22:00', to: '08:00'),
                onSave: (_) async => true,
              ),
            ),
          ],
        ),
      ),
    );
  });

  group('63 About parity', () {
    testWidgets('Default', (t) => _frame(t, '63_About_Default', _about(const UpdateIdle())));
    testWidgets('Scrolled', (t) async {
      final scroll = ScrollController(initialScrollOffset: 330);
      addTearDown(scroll.dispose);
      await _frame(t, '63_About_Scrolled', _about(const UpdateIdle(), scroll: scroll));
    });
    testWidgets('Checking-Update', (t) => _frame(t, '63_About_Checking-Update', _about(const UpdateChecking())));
    testWidgets(
      'Update-Available',
      (t) => _frame(t, '63_About_Update-Available', _about(const UpdateAvailable('1.1.0'))),
    );
    testWidgets('Up-To-Date', (t) => _frame(t, '63_About_Up-To-Date', _about(const UpdateLatest())));
    testWidgets(
      'Diagnostic-ID-Copied',
      (t) => _frame(t, '63_About_Diagnostic-ID-Copied', _about(const UpdateIdle(), toast: 'Diagnostic ID copied')),
    );
  });

  group('65 Help Center parity', () {
    const home = HelpPage(categories: _cats, articles: [..._faqTop]);
    const category = HelpPage(categories: _cats, articles: _faq);
    const calls = HelpInCategory(HelpCategory(id: 'calls', title: 'Calls & Billing', icon: HelpIcon.phone));
    testWidgets('Default', (t) => _help(t, '65_Help-Center_Default', const HelpState(body: HelpLoaded(home))));
    testWidgets(
      'Category',
      (t) => _help(t, '65_Help-Center_Category', const HelpState(query: calls, body: HelpLoaded(category))),
    );
    testWidgets(
      'Article-Open',
      (t) => _help(
        t,
        '65_Help-Center_Article-Open',
        const HelpState(query: calls, body: HelpLoaded(category), openArticle: 'HA-101'),
      ),
    );
    testWidgets(
      'Helpful-Thanks',
      (t) => _help(
        t,
        '65_Help-Center_Helpful-Thanks',
        const HelpState(query: calls, body: HelpLoaded(category), openArticle: 'HA-101', feedback: {'HA-101': true}),
        toast: 'Thanks for your feedback',
      ),
    );
    testWidgets(
      'Search-Results',
      (t) => _help(
        t,
        '65_Help-Center_Search-Results',
        HelpState(
          query: const HelpSearch('refund'),
          body: HelpLoaded(HelpPage(categories: _cats, articles: [_faq[3], _faq[0]])),
        ),
        query: 'refund',
      ),
    );
    testWidgets(
      'No-Results',
      (t) => _help(
        t,
        '65_Help-Center_No-Results',
        const HelpState(
          query: HelpSearch('xyz'),
          body: HelpLoaded(HelpPage(categories: _cats, articles: [])),
        ),
        query: 'xyz',
      ),
    );
    testWidgets(
      'Offline-Cached',
      (t) => _help(t, '65_Help-Center_Offline-Cached', const HelpState(body: HelpLoaded(home, cached: true))),
    );
  });
}
