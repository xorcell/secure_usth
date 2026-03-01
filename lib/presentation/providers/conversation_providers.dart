import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/utils/device_info_helper.dart';
import '../../data/datasources/local/conversation_local_datasource.dart';
import '../../data/datasources/remote/conversation_remote_datasource.dart';
import '../../data/repositories/conversation_repository_impl.dart';
import '../../domain/entities/conversation.dart';
import '../../domain/entities/message.dart';
import '../../domain/repositories/conversation_repository.dart';
import '../../domain/usecases/conversation/get_conversations_usecase.dart';
import '../../domain/usecases/conversation/get_conversation_history_usecase.dart';
import '../../domain/usecases/conversation/send_message_usecase.dart';
import 'core_providers.dart';
import 'websocket_providers.dart';
import 'auth_providers.dart';
import 'device_providers.dart';

// Data sources
final conversationRemoteDataSourceProvider = Provider<ConversationRemoteDataSource>((ref) {
  return ConversationRemoteDataSourceImpl(dio: ref.read(dioProvider));
});

final conversationLocalDataSourceProvider = Provider<ConversationLocalDataSource>((ref) {
  return ConversationLocalDataSourceImpl(sharedPreferences: ref.read(sharedPreferencesProvider));
});

// Conversation Repository Provider
final conversationRepositoryProvider = Provider<ConversationRepository>((ref) {
  return ConversationRepositoryImpl(
    remoteDataSource: ref.read(conversationRemoteDataSourceProvider),
    localDataSource: ref.read(conversationLocalDataSourceProvider),
    deviceRemoteDataSource: ref.read(deviceRemoteDataSourceProvider),
    authLocalDataSource: ref.read(authLocalDataSourceProvider),
    networkInfo: ref.read(networkInfoProvider),
    encryptionService: ref.read(encryptionServiceProvider),
  );
});

// Use Cases
final getConversationsUseCaseProvider = Provider<GetConversationsUseCase>((ref) {
  return GetConversationsUseCase(ref.read(conversationRepositoryProvider));
});

final getConversationHistoryUseCaseProvider = Provider<GetConversationHistoryUseCase>((ref) {
  return GetConversationHistoryUseCase(ref.read(conversationRepositoryProvider));
});

final sendMessageUseCaseProvider = Provider<SendMessageUseCase>((ref) {
  return SendMessageUseCase(
    conversationRepository: ref.read(conversationRepositoryProvider),
    wsRepository: ref.read(websocketRepositoryProvider),
  );
});

// Conversations List State
class ConversationsState {
  final List<Conversation> conversations;
  final bool isLoading;
  final String? errorMessage;

  ConversationsState({
    required this.conversations,
    this.isLoading = false,
    this.errorMessage,
  });

  ConversationsState copyWith({
    List<Conversation>? conversations,
    bool? isLoading,
    String? errorMessage,
  }) {
    return ConversationsState(
      conversations: conversations ?? this.conversations,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

// Conversations Notifier
class ConversationsNotifier extends StateNotifier<ConversationsState> {
  final Ref ref;

  ConversationsNotifier({required this.ref})
      : super(ConversationsState(conversations: []));

  Future<void> loadConversations() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    final getConversationsUseCase = ref.read(getConversationsUseCaseProvider);
    final result = await getConversationsUseCase();

    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        errorMessage: failure.message,
      ),
      (conversations) => state = state.copyWith(
        conversations: conversations,
        isLoading: false,
        errorMessage: null,
      ),
    );
  }

  void addOrUpdateConversation(Conversation conversation) {
    final existingIndex = state.conversations.indexWhere(
      (c) => c.recipient == conversation.recipient,
    );

    if (existingIndex >= 0) {
      final updated = List<Conversation>.from(state.conversations);
      updated[existingIndex] = conversation;
      state = state.copyWith(conversations: updated);
    } else {
      state = state.copyWith(
        conversations: [conversation, ...state.conversations],
      );
    }
  }
}

// Conversations Provider
final conversationsProvider =
    StateNotifierProvider<ConversationsNotifier, ConversationsState>((ref) {
  return ConversationsNotifier(ref: ref);
});

// Individual Chat State
class ChatState {
  final String recipientUsername;
  final List<Message> messages;
  final bool isLoading;
  final bool isSending;
  final String? errorMessage;

  ChatState({
    required this.recipientUsername,
    required this.messages,
    this.isLoading = false,
    this.isSending = false,
    this.errorMessage,
  });

  ChatState copyWith({
    String? recipientUsername,
    List<Message>? messages,
    bool? isLoading,
    bool? isSending,
    String? errorMessage,
  }) {
    return ChatState(
      recipientUsername: recipientUsername ?? this.recipientUsername,
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      errorMessage: errorMessage,
    );
  }
}

// Chat Notifier
class ChatNotifier extends StateNotifier<ChatState> {
  final String recipientUsername;
  final Ref ref;

  ChatNotifier({
    required this.recipientUsername,
    required this.ref,
  }) : super(ChatState(recipientUsername: recipientUsername, messages: [])) {
    loadMessages();
    _listenToWebSocketMessages();
  }

  void _listenToWebSocketMessages() {
    // Listen to WebSocket messages
    ref.listen(websocketMessageStreamProvider, (previous, next) {
      next.when(
        data: (wsResponse) async {
          // Only process message.payload type
          if (wsResponse.type == 'message.payload' && wsResponse.payload != null) {
            final payload = wsResponse.payload!;

            // Get current username to check if message is for us
            final currentUsername = await ref.read(authLocalDataSourceProvider).getUsername();

            // Check if this message is for the current chat
            if (payload.from.username == recipientUsername &&
                payload.to.username == currentUsername) {
              try {
                // Decrypt the message
                final deviceId = await DeviceInfoHelper.getOrCreateDeviceId();
                final encryptionService = ref.read(encryptionServiceProvider);

                final decryptedContent = await encryptionService.decryptMsg(
                  payload: payload,
                  deviceId: deviceId,
                );

                print('Message decrypted: $decryptedContent');

                // Create message entity and add to chat
                final message = Message(
                  sender: payload.from.username,
                  recipient: payload.to.username,
                  content: decryptedContent,
                  timestamp: DateTime.now(),
                  isSent: false,
                );

                addReceivedMessage(message);
              } catch (e) {
                print('Decrypt failed: $e');

                // Add encrypted message as fallback
                final message = Message(
                  sender: payload.from.username,
                  recipient: payload.to.username,
                  content: '[Encrypted message]',
                  timestamp: DateTime.now(),
                  isSent: false,
                );

                addReceivedMessage(message);
              }
            }
          }
        },
        loading: () {},
        error: (error, stack) {
          print('WebSocket error: $error');
        },
      );
    });
  }

  Future<void> loadMessages() async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    final getConversationHistoryUseCase = ref.read(getConversationHistoryUseCaseProvider);
    final result = await getConversationHistoryUseCase(recipientUsername);

    result.fold(
      (failure) => state = state.copyWith(
        isLoading: false,
        errorMessage: failure.message,
      ),
      (messages) => state = state.copyWith(
        messages: messages,
        isLoading: false,
        errorMessage: null,
      ),
    );
  }

  Future<void> sendMessage(String plaintext) async {
    state = state.copyWith(isSending: true, errorMessage: null);

    try {
      final deviceId = await DeviceInfoHelper.getOrCreateDeviceId();
      final username = ref.read(sharedPreferencesProvider).getString('username');

      if (username == null) {
        state = state.copyWith(
          isSending: false,
          errorMessage: 'No username found',
        );
        return;
      }

      final sendMessageUseCase = ref.read(sendMessageUseCaseProvider);
      final encryptionService = ref.read(encryptionServiceProvider);

      final result = await sendMessageUseCase(
        currentUsername: username,
        currentDeviceId: deviceId,
        recipientUsername: recipientUsername,
        content: plaintext,
        encryptionService: encryptionService,
      );

      result.fold(
        (failure) {
          state = state.copyWith(
            isSending: false,
            errorMessage: failure.message,
          );
        },
        (message) {
          state = state.copyWith(
            messages: [...state.messages, message],
            isSending: false,
            errorMessage: null,
          );
        },
      );
    } catch (e) {
      state = state.copyWith(
        isSending: false,
        errorMessage: 'Failed to send message: $e',
      );
    }
  }

  void addReceivedMessage(Message message) {
    state = state.copyWith(
      messages: [...state.messages, message],
    );
  }
}

// Chat Provider (Family provider for multiple chats)
final chatProvider =
    StateNotifierProvider.family<ChatNotifier, ChatState, String>((ref, recipientUsername) {
  return ChatNotifier(
    recipientUsername: recipientUsername,
    ref: ref,
  );
});
