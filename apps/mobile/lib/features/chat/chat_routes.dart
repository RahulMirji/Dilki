import 'package:dilki_mobile/core/routing/routes.dart';
import 'package:dilki_mobile/features/chat/conversation/conversation_screen.dart';
import 'package:dilki_mobile/features/chat/list/chat_list_screen.dart';

/// UI Phase 4: 27, 28. Screen builders by design ID, merged into `screenBuilders`.
final Map<String, ScreenBuilder> chatScreens = {
  '27': (params) => ChatListScreen(params: params),
  '28': (params) => ConversationScreen(params: params),
};
