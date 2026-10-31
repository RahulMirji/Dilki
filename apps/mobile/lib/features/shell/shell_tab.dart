import 'package:frndu_mobile/core/session/session_info.dart';
import 'package:frndu_mobile/shared/widgets/icons/lucide_icon.dart';

/// A tab root of the app shell and the design screen it opens.
enum ShellTab {
  explore('13', LucideGlyph.compass),
  messages('27', LucideGlyph.messageCircle),
  wallet('30', LucideGlyph.wallet),
  profile('40', LucideGlyph.user),
  hostDashboard('24', LucideGlyph.layoutDashboard),
  hostMessages('27', LucideGlyph.messageCircle),
  hostLeaderboard('69', LucideGlyph.crown),
  hostEarnings('32', LucideGlyph.wallet),
  hostProfile('26', LucideGlyph.user);

  const ShellTab(this.screenId, this.glyph);

  final String screenId;
  final LucideGlyph glyph;

  static const userTabs = [explore, messages, wallet, profile];
  static const hostTabs = [hostDashboard, hostMessages, hostLeaderboard, hostEarnings, hostProfile];

  bool get isHost => hostTabs.contains(this);

  /// The tabs of the bar this tab belongs to.
  List<ShellTab> get bar => isHost ? hostTabs : userTabs;

  bool get isMessages => this == messages || this == hostMessages;

  /// 27 Chat List is a tab root in both bars: the host bar while the account is in host mode.
  static ShellTab messagesFor(UserRole role) => role == UserRole.host ? hostMessages : messages;
}
