import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/datasources/remote/websocket_datasource.dart';
import '../../data/repositories/websocket_repository_impl.dart';
import '../../domain/repositories/websocket_repository.dart';
import '../../data/models/websocket/ws_response.dart';
import 'core_providers.dart';
import 'auth_providers.dart';

// WebSocket Data Source
final websocketDataSourceProvider = Provider<WebSocketDataSource>((ref) {
  return WebSocketDataSourceImpl();
});

// WebSocket Repository
final websocketRepositoryProvider = Provider<WebSocketRepository>((ref) {
  return WebSocketRepositoryImpl(
    dataSource: ref.read(websocketDataSourceProvider),
  );
});

// WebSocket Connection State
enum WebSocketStatus { disconnected, connecting, connected, error }

class WebSocketState {
  final WebSocketStatus status;
  final String? errorMessage;

  WebSocketState({
    required this.status,
    this.errorMessage,
  });

  WebSocketState copyWith({
    WebSocketStatus? status,
    String? errorMessage,
  }) {
    return WebSocketState(
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }
}

// WebSocket Notifier
class WebSocketNotifier extends StateNotifier<WebSocketState> {
  final Ref ref;

  WebSocketNotifier({required this.ref})
      : super(WebSocketState(status: WebSocketStatus.disconnected));

  Future<void> connect() async {
    print('WebSocket: connecting');
    state = state.copyWith(status: WebSocketStatus.connecting);

    // Get auth info
    final authState = ref.read(authProvider);
    if (authState.user == null) {
      print('WebSocket: no user');
      state = state.copyWith(
        status: WebSocketStatus.error,
        errorMessage: 'No authenticated user',
      );
      return;
    }

    // Get token from auth local datasource
    final authLocalDataSource = ref.read(authLocalDataSourceProvider);
    final token = await authLocalDataSource.getToken();
    if (token == null) {
      print('WebSocket: no token');
      state = state.copyWith(
        status: WebSocketStatus.error,
        errorMessage: 'No token found',
      );
      return;
    }

    print('WebSocket: token ok');

    // Get device ID
    final deviceIdAsync = await ref.read(deviceIdProvider.future);
    print('WebSocket: device $deviceIdAsync');

    final repository = ref.read(websocketRepositoryProvider);
    print('WebSocket: calling connect');

    final result = await repository.connect(
      token,
      authState.user!.username,
      deviceIdAsync,
    );

    result.fold(
      (failure) {
        print('WebSocket: failed - ${failure.message}');
        state = state.copyWith(
          status: WebSocketStatus.error,
          errorMessage: failure.message,
        );
      },
      (_) {
        print('WebSocket: connected');
        state = state.copyWith(status: WebSocketStatus.connected);
      },
    );
  }

  Future<void> disconnect() async {
    final repository = ref.read(websocketRepositoryProvider);
    await repository.disconnect();
    state = WebSocketState(status: WebSocketStatus.disconnected);
  }
}

// WebSocket State Provider
final websocketProvider = StateNotifierProvider<WebSocketNotifier, WebSocketState>((ref) {
  return WebSocketNotifier(ref: ref);
});

// WebSocket Message Stream
final websocketMessageStreamProvider = StreamProvider<WsResponse>((ref) {
  final dataSource = ref.read(websocketDataSourceProvider);
  return dataSource.messageStream;
});