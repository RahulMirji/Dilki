import 'dart:math' as math;

import 'package:dilki_mobile/core/theme/app_text.dart';
import 'package:dilki_mobile/core/theme/host_dashboard_theme.dart';
import 'package:dilki_mobile/l10n/app_localizations.dart';
import 'package:dilki_mobile/shared/widgets/avatar/avatar.dart';
import 'package:dilki_mobile/shared/widgets/feedback/skeleton.dart';
import 'package:dilki_mobile/shared/widgets/hosts/diamond_pill.dart';
import 'package:dilki_mobile/shared/widgets/text/ftext.dart';
import 'package:flutter/widgets.dart';

/// Measures the real localized greeting and controls before choosing a single row.
/// When space runs out, controls move below the identity and the name can wrap.
class HomeHeaderLayout {
  const HomeHeaderLayout({required this.stacked, required this.top, required this.height, required this.balanceWidth});
  final bool stacked;
  final double top, height, balanceWidth;
  double get extra => math.max(0, top + height - 103);

  factory HomeHeaderLayout.measure(
    BuildContext context, {
    required double width,
    required String? name,
    required String? balance,
    required bool showFilters,
    required bool failed,
  }) {
    final l = AppLocalizations.of(context);
    final greeting = name == null ? l.navExplore : l.dashGreeting(name);
    double measure(String text, FStyle style, {double maxWidth = double.infinity, bool height = false}) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: style.textStyle(text: text),
        ),
        strutStyle: style.strut,
        textScaler: MediaQuery.textScalerOf(context),
        textDirection: Directionality.of(context),
      )..layout(maxWidth: math.max(1, maxWidth));
      final result = height ? painter.height : painter.width;
      painter.dispose();
      return result;
    }

    final pill = balance == null ? 0.0 : math.min(DiamondPill.compactWidth(context, balance), width * .32);
    final controls = (showFilters ? 40.0 : 0.0) + (showFilters && balance != null ? 8 : 0) + pill;
    final identityRoom = width - 54 - (controls > 0 ? controls + 8 : 0);
    final greetingWidth = name == null && !failed ? 120.0 : measure(greeting, HostDashboardText.greeting);
    final welcomeWidth = measure(l.dashWelcomeBack, HostDashboardText.welcome);
    final stacked = controls > 0 && identityRoom < math.max(greetingWidth, welcomeWidth);
    final identityWidth = stacked ? width - 54 : identityRoom;
    final identityHeight = name == null && !failed
        ? 24.0
        : measure(greeting, HostDashboardText.greeting, maxWidth: identityWidth, height: true) +
              2 +
              measure(l.dashWelcomeBack, HostDashboardText.welcome, maxWidth: identityWidth, height: true);
    return HomeHeaderLayout(
      stacked: stacked,
      top: math.max(55, MediaQuery.paddingOf(context).top + 8),
      height: math.max(44, identityHeight) + (stacked ? 48 : 0),
      balanceWidth: pill,
    );
  }
}

/// Shares the measured extent with feed padding, fades and scroll notifications.
class HomeHeaderScope extends InheritedWidget {
  const HomeHeaderScope({super.key, required this.layout, required super.child});
  final HomeHeaderLayout layout;
  static HomeHeaderLayout of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HomeHeaderScope>()!.layout;
  @override
  bool updateShouldNotify(HomeHeaderScope oldWidget) => layout != oldWidget.layout;
}

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.name,
    required this.initial,
    required this.avatar,
    required this.balance,
    required this.failed,
    required this.filter,
    required this.onAvatar,
    required this.onBalance,
  });
  final String? name, initial, balance;
  final ImageProvider? avatar;
  final bool failed;
  final Widget? filter;
  final VoidCallback onAvatar, onBalance;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context), layout = HomeHeaderScope.of(context);
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?filter,
        if (filter != null && balance != null) const SizedBox(width: 8),
        if (balance != null)
          SizedBox(
            width: layout.balanceWidth,
            child: DiamondPill(
              value: balance!,
              semanticLabel: l.diamondPillSemantics(balance!),
              onTap: onBalance,
              compact: true,
            ),
          ),
      ],
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Semantics(
              button: true,
              label: l.homeMenu,
              onTap: onAvatar,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAvatar,
                child: DilkiAvatar(size: 44, image: avatar, initial: initial),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: name == null && !failed
                  ? const Skeleton(width: 120, height: 24)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FText(name == null ? l.navExplore : l.dashGreeting(name!), style: HostDashboardText.greeting),
                        const SizedBox(height: 2),
                        FText(l.dashWelcomeBack, style: HostDashboardText.welcome),
                      ],
                    ),
            ),
            if (!layout.stacked && (filter != null || balance != null)) ...[const SizedBox(width: 8), controls],
          ],
        ),
        if (layout.stacked) ...[
          const SizedBox(height: 8),
          Align(alignment: AlignmentDirectional.centerEnd, child: controls),
        ],
      ],
    );
  }
}
