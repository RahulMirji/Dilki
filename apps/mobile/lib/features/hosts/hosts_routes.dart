import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/hosts/profile/host_profile_screen.dart';
import 'package:dilki_mobile/features/hosts/search/filter_search_screen.dart';

/// UI Phase 2: 14 Filter & Search, 16 Host Profile. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> hostsScreens = {
  '14': (params) => FilterSearchScreen(params: params),
  '16': (params) => HostProfileScreen(params: params),
};
