import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dilki_mobile/core/network/app_failure.dart';
import 'package:dilki_mobile/features/settings/data/my_profile.dart';
import 'package:dilki_mobile/features/settings/data/theme_choice.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_controller.dart';
import 'package:dilki_mobile/features/settings/profile/settings_profile_view.dart';
import 'package:dilki_mobile/features/shell/app_shell_view.dart';
import 'package:dilki_mobile/features/shell/shell_tab.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/buttons/dilki_button.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/feedback/spinner.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/bottom_nav.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:dilki_mobile/shared/widgets/surfaces/glass.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

class _AccountResponse implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode({
      'id': '00000000-0000-4000-8000-000000000001',
      'nickname': 'Saved name',
      'avatar_url': null,
      'date_of_birth': '1998-03-12',
      'gender': 'FEMALE',
      'state': 'KA',
      'languages': ['kn'],
      'phone_masked': '+91******1234',
    }),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
  @override
  void close({bool force = false}) {}
}

MyProfile _fixture([Map<String, Object?> fields = const {}]) => MyProfile.fromJson({
  'nickname': null,
  'avatar_url': null,
  'date_of_birth': null,
  'gender': null,
  'state': null,
  'languages': <String>[],
  'phone_masked': '',
  ...fields,
});

void main() {
  test('real account response accepts nullable values but rejects missing required fields', () async {
    final repo = MyProfileRemote(Dio()..httpClientAdapter = _AccountResponse());
    final profile = await repo.load();
    expect(profile.nickname, 'Saved name');
    expect(profile.publicId, isNull);
    expect(profile.dateOfBirth, DateTime(1998, 3, 12));
    expect(profile.phoneMasked, '+91******1234');
    expect(repo.canUpdate, isTrue);
    expect(() => MyProfile.fromJson({}), throwsA(isA<ContractFailure>()));
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final size in [const Size(320, 568), const Size(448, 997)]) {
      for (final host in [false, true]) {
        testWidgets(
          'complete ${host ? 'host' : 'user'} profile retains every unavailable section in ${locale.languageCode} at $size',
          (t) async {
            t.platformDispatcher.textScaleFactorTestValue = 1.3;
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
            final view = SettingsProfileView(
              state: SettingsProfileLoaded(_fixture()),
              host: host,
              tabRoot: true,
              online: true,
              showTheme: false,
              theme: ThemeChoice.system,
              version: null,
              avatarImage: null,
              onBack: () {},
              onRetry: () {},
              onOpen: (_) {},
            );
            await pumpFrame(
              t,
              AppShellView(
                tab: host ? ShellTab.hostProfile : ShellTab.profile,
                unreadChats: null,
                onTab: (_) {},
                child: view,
              ),
              locale: locale,
              size: size,
            );
            for (final key in ['profile-identity', 'profile-personal-details', if (!host) 'profile-wallet']) {
              final section = find.byKey(ValueKey(key));
              expect(section, findsOneWidget);
              await t.ensureVisible(section);
              await t.pumpAndSettle();
              await t.pump();
              expect(t.takeException(), isNull, reason: key);
            }
            final l = lookupAppLocalizations(locale);
            final logout = find.byWidgetPredicate((w) => w is DilkiButton && w.label == l.settingsLogOut);
            await t.ensureVisible(logout);
            await t.pumpAndSettle();
            await t.pump();
            expect(t.getRect(logout).bottom, lessThanOrEqualTo(t.getRect(find.byType(DilkiBottomNav)).top));
            expect(find.text(l.dashMetricUnavailable), findsWidgets);
            expect(find.text('0'), findsNothing);
            expect(find.text('0/min'), findsNothing);
            expect(t.takeException(), isNull);
            await t.pumpWidget(const SizedBox.shrink());
          },
        );
      }
    }
  }

  for (final host in [false, true]) {
    testWidgets('${host ? 'host' : 'user'} identity uses a stable skeleton until the account loads', (t) async {
      SettingsProfileView page(SettingsProfileState state) => SettingsProfileView(
        state: state,
        host: host,
        tabRoot: true,
        online: true,
        showTheme: false,
        theme: ThemeChoice.system,
        version: null,
        avatarImage: null,
        onBack: () {},
        onRetry: () {},
        onOpen: (_) {},
      );
      await pumpFrame(t, page(const SettingsProfileLoading()));
      final card = find.byType(ProfileIdentityCard);
      expect(find.descendant(of: card, matching: find.byType(Skeleton)), findsNWidgets(3));
      expect(find.descendant(of: card, matching: find.byType(DilkiSpinner)), findsNothing);
      final height = t.getSize(card).height;
      final output = Platform.environment['DILKI_PROFILE_PREVIEW'];
      if (output != null) {
        Directory(output).createSync(recursive: true);
        File('$output/${host ? 'host' : 'user'}-loading.png').writeAsBytesSync(img.encodePng(await captureFrame(t)));
      }
      await pumpFrame(t, page(SettingsProfileLoaded(_fixture({'nickname': 'Shreya M'}))));
      expect(find.descendant(of: card, matching: find.byType(Skeleton)), findsNothing);
      expect(find.text('Shreya M'), findsOneWidget);
      expect(t.getSize(card).height, height);
      expect(t.takeException(), isNull);
    });

    testWidgets('${host ? 'host' : 'user'} identity has no ID and a card-centered edit pencil', (t) async {
      final actions = <SettingsDestination>[];
      await pumpFrame(
        t,
        SettingsProfileView(
          state: SettingsProfileLoaded(_fixture({'public_id': '12345678'})),
          host: host,
          tabRoot: true,
          online: true,
          showTheme: false,
          theme: ThemeChoice.system,
          version: null,
          avatarImage: null,
          fallbackName: 'Actual account',
          onBack: () {},
          onRetry: () {},
          onOpen: actions.add,
        ),
      );
      expect(find.text('Actual account'), findsOneWidget);
      expect(find.textContaining('12345678'), findsNothing);
      expect(find.text('Edit profile'), findsNothing);
      expect(t.getCenter(find.byKey(ProfileIdentityCard.editKey)).dy, t.getCenter(find.byType(ProfileIdentityCard)).dy);
      expect(
        find.descendant(of: find.byKey(ProfileIdentityCard.editKey), matching: find.byType(Glass)),
        findsOneWidget,
      );
      expect(t.getSize(find.byKey(ProfileIdentityCard.editKey)), const Size(48, 48));
      await t.tap(find.byKey(ProfileIdentityCard.editKey));
      expect(actions, [SettingsDestination.editProfile]);
      actions.clear();
      final theme = find.text('Theme');
      await t.ensureVisible(theme);
      await t.pumpAndSettle();
      await t.tap(theme);
      expect(actions, isEmpty);
      expect(find.text('Activity'), findsNothing);
      expect(find.text('Purchase history'), host ? findsNothing : findsOneWidget);
      if (!host) {
        final wallet = find.byKey(const ValueKey('profile-wallet'));
        final personal = find.byKey(const ValueKey('profile-personal-details'));
        expect(t.getRect(wallet).top, lessThan(t.getRect(personal).top));
        final walletAction = find.descendant(
          of: wallet,
          matching: find.byWidgetPredicate((w) => w is ProfileActionRow && w.label == 'Wallet'),
        );
        final history = find.descendant(of: wallet, matching: find.text('Purchase history'));
        expect(t.getRect(walletAction).bottom, lessThan(t.getRect(history).top));
      }
      final account = find.byWidgetPredicate((w) => w is ProfileSection && w.title == 'Account');
      final blocked = find.descendant(
        of: account,
        matching: find.byWidgetPredicate((w) => w is ProfileActionRow && w.label == 'Blocked users'),
      );
      expect(blocked, findsOneWidget);
      await t.ensureVisible(blocked);
      await t.pumpAndSettle();
      await t.tap(blocked);
      expect(actions, [SettingsDestination.blocked]);
      final language = find.descendant(
        of: account,
        matching: find.byWidgetPredicate((w) => w is ProfileActionRow && w.label == 'Language'),
      );
      await t.ensureVisible(language);
      await t.pumpAndSettle();
      final arrow = find.descendant(
        of: language,
        matching: find.byWidgetPredicate((w) => w is LucideIcon && w.glyph == LucideGlyph.chevronRight),
      );
      final english = find.descendant(of: language, matching: find.text('English'));
      expect(t.getRect(language).right - t.getRect(arrow).right, closeTo(16, 0.01));
      expect(t.getRect(arrow).left - t.getRect(english).right, closeTo(8, 0.01));
      final themeRow = find.descendant(
        of: account,
        matching: find.byWidgetPredicate((w) => w is ProfileActionRow && w.label == 'Theme'),
      );
      final lock = find.descendant(
        of: themeRow,
        matching: find.byWidgetPredicate((w) => w is LucideIcon && w.glyph == LucideGlyph.lock),
      );
      expect(t.getRect(themeRow).right - t.getRect(lock).right, closeTo(16, 0.01));
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('profile review captures', (t) async {
    final output = Platform.environment['DILKI_PROFILE_PREVIEW'];
    if (output == null) return;
    final directory = Directory(output)..createSync(recursive: true);
    final image = File('assets/avatars/v1-female-01.webp').readAsBytesSync();
    for (final host in [false, true]) {
      final scroll = ScrollController();
      final view = SettingsProfileView(
        state: SettingsProfileLoaded(
          MyProfile.fromJson({
            'nickname': 'Shreya M',
            'avatar_url': null,
            'public_id': '12345678',
            'date_of_birth': '1998-03-12',
            'gender': 'FEMALE',
            'state': 'KA',
            'languages': ['en', 'kn'],
            'phone_masked': '+91******1234',
          }),
        ),
        host: host,
        tabRoot: true,
        online: true,
        showTheme: false,
        theme: ThemeChoice.system,
        version: '1.0.0',
        avatarImage: MemoryImage(image),
        stateName: 'Karnataka',
        languageNames: const {'en': 'English', 'kn': 'Kannada'},
        scrollController: scroll,
        onBack: () {},
        onRetry: () {},
        onOpen: (_) {},
      );
      await pumpFrame(
        t,
        AppShellView(
          tab: host ? ShellTab.hostProfile : ShellTab.profile,
          unreadChats: null,
          onTab: (_) {},
          dashboardStyle: true,
          child: view,
        ),
      );
      for (var i = 0; i < 3; i++) {
        if (i > 0) {
          scroll.jumpTo((i * 600.0).clamp(0.0, scroll.position.maxScrollExtent));
          await t.pump();
        }
        File(
          '${directory.path}/${host ? 'host' : 'user'}-$i.png',
        ).writeAsBytesSync(img.encodePng(await captureFrame(t)));
      }
      await t.pumpWidget(const SizedBox.shrink());
      scroll.dispose();
    }
  });
}
