import 'package:frndu_mobile/core/routing/routes.dart';
import 'package:frndu_mobile/features/chat/conversation/conversation_screen.dart';

/// UI Phase 4: 27, 28. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> chatScreens = {'28': (params) => ConversationScreen(params: params)};
