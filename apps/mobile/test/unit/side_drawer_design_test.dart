import 'dart:io';

import 'package:dilki_mobile/core/theme/app_colors.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/features/shell/data/shell_repository.dart';
import 'package:dilki_mobile/features/shell/shell_controller.dart';
import 'package:dilki_mobile/features/shell/side_drawer_view.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/background/dilki_background.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/icons/lucide_icon.dart';
import 'package:dilki_mobile/shared/widgets/navigation/side_drawer.dart';
import 'package:dilki_mobile/shared/widgets/profile/profile_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../support/frame_harness.dart';

const _summary = ShellSummary(
  nickname: 'Shreya M',
  publicId: '4821930',
  avatarUrl: null,
  diamondBalance: 1250,
  availableEarnings: 12400,
  isApprovedHost: false,
  unreadChats: 0,
);

Future<void> _pump(
  WidgetTester t, {
  required bool host,
  ShellState state = const ShellLoaded(_summary),
  Size size = const Size(390, 844),
  Locale locale = const Locale('en'),
  double textScale = 1,
  ValueChanged<DrawerEntry>? onEntry,
  VoidCallback? onProfile,
  VoidCallback? onEdit,
  VoidCallback? onLogout,
  VoidCallback? onRetry,
  VoidCallback? onClose,
}) async {
  t.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await pumpFrame(
    t,
    Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          host
              ? const DilkiBackground.dashboard(child: SizedBox.expand())
              : const DilkiBackground(child: SizedBox.expand()),
          SideDrawerView(
            state: state,
            host: host,
            dashboardBackground: host,
            progress: 1,
            version: null,
            avatarImage: MemoryImage(File('assets/avatars/v1-female-01.webp').readAsBytesSync()),
            onEntry: onEntry ?? (_) {},
            onProfile: onProfile ?? () {},
            onEditProfile: onEdit ?? () {},
            onLogOut: onLogout ?? () {},
            onClose: onClose ?? () {},
            onRetry: onRetry ?? () {},
          ),
        ],
      ),
    ),
    locale: locale,
    size: size,
  );
  await t.pumpAndSettle();
}

void main() {
  for (final dashboard in [false, true]) {
    for (final size in [const Size(320, 568), const Size(390, 844), const Size(448, 997)]) {
      for (final progress in [0.45, 1.0]) {
        testWidgets(
          '${dashboard ? 'host' : 'user'} drawer artwork matches the full viewport at $size, progress $progress',
          (t) async {
            Widget scene({required bool drawer}) => Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  if (dashboard)
                    const DilkiBackground.dashboard(child: SizedBox.expand())
                  else
                    const DilkiBackground(child: SizedBox.expand()),
                  if (drawer)
                    SideDrawer(
                      progress: progress,
                      dashboardBackground: dashboard,
                      header: const SizedBox.shrink(),
                      groups: const [],
                      logOut: DrawerItem(label: 'Log Out', glyph: LucideGlyph.logOut, onTap: () {}),
                      version: null,
                      closeLabel: 'Close',
                      onClose: () {},
                    ),
                ],
              ),
            );
            await pumpFrame(t, scene(drawer: false), size: size);
            final page = await captureFrame(t);
            await pumpFrame(t, scene(drawer: true), size: size);
            final drawer = await captureFrame(t);
            final edge = sideDrawerWidth(size.width) * progress;
            var difference = 0.0;
            var samples = 0;
            // Compare the cloud/curve on the inside of the seam with the unobscured
            // page at the same global coordinates, including during the drawer slide.
            for (var x = ((edge - 10) * frameScale).round(); x < ((edge - 4) * frameScale).round(); x += 2) {
              for (var y = 0; y < (size.height * frameScale).round(); y += 3) {
                final expected = page.getPixel(x, y);
                final actual = drawer.getPixel(x, y);
                difference +=
                    (actual.r - expected.r).abs() + (actual.g - expected.g).abs() + (actual.b - expected.b).abs();
                samples += 3;
              }
            }
            expect(
              difference / samples,
              lessThan(1),
              reason: 'Drawer clouds and arcs must retain the page coordinates',
            );
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }

  for (final host in [false, true]) {
    testWidgets('${host ? 'host' : 'user'} drawer matches the compact shared design and existing app colors', (
      t,
    ) async {
      var profile = 0, edit = 0, logout = 0;
      final entries = <DrawerEntry>[];
      await _pump(
        t,
        host: host,
        onProfile: () => profile++,
        onEdit: () => edit++,
        onLogout: () => logout++,
        onEntry: entries.add,
      );
      final l = lookupAppLocalizations(const Locale('en'));
      final card = find.byType(ProfileIdentityCard);
      expect(t.widget<ProfileIdentityCard>(card).compact, isTrue);
      expect(t.getSize(card).height, inInclusiveRange(96, 112));
      expect(t.getSize(card).width, sideDrawerWidth(390) - 32);
      expect(t.getCenter(find.byKey(ProfileIdentityCard.editKey)).dy, t.getCenter(card).dy);
      expect(find.text('4821930'), findsNothing);
      expect(find.text('1,250'), findsNothing);
      expect(find.text('12,400'), findsNothing);
      expect(find.text(l.drawerBlocked), findsNothing);
      expect(find.text(l.drawerAbout), findsNothing);
      expect(find.text(l.drawerSwitchToUser), findsNothing);
      await t.tap(find.byKey(ProfileIdentityCard.nameKey));
      expect(profile, 1);
      await t.tap(find.byKey(ProfileIdentityCard.editKey));
      expect(edit, 1);
      expect(profile, 1, reason: 'the pencil must not also open account settings');
      final expected = DrawerEntry.groups(host: host, canSwitchToHost: false).expand((group) => group).toList();
      expect(expected, hasLength(7));
      for (final entry in expected) {
        final row = find.widgetWithText(DrawerRow, entry.label(l));
        await t.ensureVisible(row);
        await t.tap(row);
        await t.pump();
      }
      expect(entries, expected);
      final language = find.widgetWithText(DrawerRow, l.drawerLanguage);
      await t.ensureVisible(language);
      final value = find.descendant(of: language, matching: find.text(l.languageNativeName));
      final chevron = find.descendant(
        of: language,
        matching: find.byWidgetPredicate((w) => w is LucideIcon && w.glyph == LucideGlyph.chevronRight),
      );
      expect(t.getRect(language).right - t.getRect(chevron).right, closeTo(12, 0.01));
      expect(t.getRect(chevron).left - t.getRect(value).right, closeTo(8, 0.01));
      for (final tile in t.widgetList<ProfileIconTile>(find.byType(ProfileIconTile))) {
        expect(tile.color, HostDashboardColors.blue);
      }
      final footer = find.byKey(SideDrawer.logoutKey);
      await t.ensureVisible(footer);
      expect(t.getRect(footer).bottom, closeTo(844 - 34 - 16, 0.01));
      final surface = find.descendant(
        of: footer,
        matching: find.byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration),
      );
      expect((t.widget<Container>(surface).decoration! as BoxDecoration).color, AppColors.coralTint);
      await t.tap(footer);
      expect(logout, 1);
      expect(t.takeException(), isNull);
      final output = Platform.environment['DILKI_DRAWER_PREVIEW'];
      if (output != null) {
        Directory(output).createSync(recursive: true);
        File('$output/${host ? 'host' : 'user'}.png').writeAsBytesSync(img.encodePng(await captureFrame(t)));
      }
    });

    for (final state in [const ShellLoading(), const ShellFailed()]) {
      testWidgets(
        '${host ? 'host' : 'user'} drawer keeps loading and failure actions reachable in ${state.runtimeType}',
        (t) async {
          var retries = 0, logouts = 0;
          await _pump(
            t,
            host: host,
            state: state,
            size: const Size(320, 568),
            textScale: 1.6,
            onRetry: () => retries++,
            onLogout: () => logouts++,
          );
          final l = lookupAppLocalizations(const Locale('en'));
          if (state is ShellLoading) {
            expect(find.byType(Skeleton), findsNWidgets(3));
          } else {
            await t.tap(find.text(l.drawerLoadError));
            expect(retries, 1);
          }
          await t.ensureVisible(find.byKey(SideDrawer.logoutKey));
          await t.tap(find.byKey(SideDrawer.logoutKey));
          expect(logouts, 1);
          expect(t.takeException(), isNull);
        },
      );
    }

    for (final locale in AppLocalizations.supportedLocales) {
      for (final (size, scale) in [
        (const Size(320, 568), 1.6),
        (const Size(320, 568), 3.2),
        (const Size(448, 997), 2.0),
        (const Size(768, 1024), 1.0),
      ]) {
        testWidgets(
          '${host ? 'host' : 'user'} drawer stays reachable in ${locale.languageCode} at $size and $scale text',
          (t) async {
            var logouts = 0;
            await _pump(t, host: host, locale: locale, size: size, textScale: scale, onLogout: () => logouts++);
            expect(t.takeException(), isNull);
            final footer = find.byKey(SideDrawer.logoutKey);
            await t.ensureVisible(footer);
            await t.pump();
            expect(t.getRect(footer).bottom, lessThanOrEqualTo(size.height - 34));
            expect(t.getRect(footer).left, greaterThanOrEqualTo(16));
            expect(t.getRect(footer).right, lessThanOrEqualTo(360));
            await t.tap(footer);
            expect(logouts, 1);
            expect(t.takeException(), isNull);
          },
        );
      }
    }
  }
}
