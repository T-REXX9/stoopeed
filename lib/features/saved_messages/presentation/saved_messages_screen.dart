import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/app_controller.dart';
import '../../chats/presentation/chat_screens.dart';

class SavedMessagesScreen extends ConsumerWidget {
  const SavedMessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final savedChat = state.chats
        .where((chat) => chat.savedMessages)
        .firstOrNull;
    return ChatConversationScreen(chatId: savedChat?.id ?? '');
  }
}
