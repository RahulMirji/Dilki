import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/chat/list/chat_list_screen.dart';

/// UI Phase 4: 27, 28. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> chatScreens = {'27': (params) => ChatListScreen(params: params)};
