import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/auth_providers.dart';
import '../../providers/conversation_providers.dart';
import '../../providers/websocket_providers.dart';
import '../auth/login_screen.dart';
import 'chat_screen.dart';
import 'new_chat_dialog.dart';
import '../../widgets/chat/conversation_title.dart';

class ConversationListScreen extends ConsumerStatefulWidget {
  const ConversationListScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<ConversationListScreen> createState() => _ConversationListScreenState();
}

class _ConversationListScreenState extends ConsumerState<ConversationListScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      // connect ws if not already
      final wsState = ref.read(websocketProvider);
      if (wsState.status != WebSocketStatus.connected) {
        print('Connecting ws');
        await ref.read(websocketProvider.notifier).connect();
      }

      ref.read(conversationsProvider.notifier).loadConversations();
    });
  }

  @override
  Widget build(BuildContext context) {
    final conversationsState = ref.watch(conversationsProvider);
    final wsState = ref.watch(websocketProvider);
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chats'),
        actions: [
          // ws status 
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: wsState.status == WebSocketStatus.connected
                      ? Colors.green.withOpacity(0.2)
                      : Colors.grey.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 8,
                      color: wsState.status == WebSocketStatus.connected
                          ? Colors.green
                          : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      wsState.status == WebSocketStatus.connected
                          ? 'Online'
                          : 'Offline',
                      style: TextStyle(
                        fontSize: 12,
                        color: wsState.status == WebSocketStatus.connected
                            ? Colors.green
                            : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          
          // logout button
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(websocketProvider.notifier).disconnect();
              await ref.read(authProvider.notifier).logout();
              
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: conversationsState.isLoading
          ? const Center(child: CircularProgressIndicator())
          : conversationsState.errorMessage != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, size: 64, color: Colors.red),
                      const SizedBox(height: 16),
                      Text(conversationsState.errorMessage!),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          ref.read(conversationsProvider.notifier).loadConversations();
                        },
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : conversationsState.conversations.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 80,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No conversations yet',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Start a new chat to begin messaging',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () async {
                        await ref.read(conversationsProvider.notifier).loadConversations();
                      },
                      child: ListView.builder(
                        itemCount: conversationsState.conversations.length,
                        itemBuilder: (context, index) {
                          final conversation = conversationsState.conversations[index];
                          return ConversationTile(
                            conversation: conversation,
                            currentUsername: currentUser?.username ?? '',
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                    recipientUsername: conversation.recipient,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await showDialog<String>(
            context: context,
            builder: (_) => const NewChatDialog(),
          );
          
          if (result != null && mounted) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ChatScreen(recipientUsername: result),
              ),
            );
          }
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}