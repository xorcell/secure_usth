import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/constants/api_constants.dart';
import '../../../core/errors/exceptions.dart';
import '../../models/websocket/ws_message_request.dart';
import '../../models/websocket/ws_response.dart';

abstract class WebSocketDataSource {
  Future<void> connect({
    required String token,
    required String deviceId,
  });

  Future<void> disconnect();

  Future<void> sendMessage(WsMessageRequest message);

  Stream<WsResponse> get messageStream;

  bool get isConnected;
}

class WebSocketDataSourceImpl implements WebSocketDataSource {
  WebSocketChannel? _channel;
  final StreamController<WsResponse> _messageController = StreamController<WsResponse>.broadcast();
  bool _isConnected = false;
  String? _currentToken;
  String? _currentDeviceId;

  @override
  bool get isConnected => _isConnected;

  @override
  Stream<WsResponse> get messageStream => _messageController.stream;

  @override
  Future<void> connect({
    required String token,
    required String deviceId,
  }) async {
    try {
      if (_isConnected) {
        await disconnect();
      }

      _currentToken = token;
      _currentDeviceId = deviceId;

      final wsUrl = '${ApiConstants.wsUrl}${ApiConstants.websocket}';
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));

      _channel!.stream.listen(
        _handleMessage,
        onError: _handleError,
        onDone: _handleDone,
        cancelOnError: false,
      );

      await _identify(token, deviceId);

      _isConnected = true;
      print('WebSocket: connected');
    } catch (e) {
      _isConnected = false;
      throw NetworkException('Failed to connect to WebSocket: $e');
    }
  }

  Future<void> _identify(String token, String deviceId) async {
    final identifyMessage = jsonEncode({
      'type': 'identify',
      'token': token,
      'deviceId': deviceId,
    });

    print('WebSocket: sending identify');
    _channel?.sink.add(identifyMessage);

    // Wait for identification response with timeout
    await for (final response in _messageController.stream.timeout(
      const Duration(seconds: 10),
      onTimeout: (sink) {
        print('WebSocket: identify timeout');
        throw NetworkException('WebSocket identification timeout');
      },
    )) {
      print('WebSocket: received ${response.type} ${response.status}');

      if (response.type == 'identified' && response.status == 'ok') {
        print('WebSocket: identified');
        break;
      } else if (response.type == 'identified' && response.status != 'ok') {
        print('WebSocket: identify failed ${response.status}');
        throw NetworkException('WebSocket identification failed');
      }
    }
  }

  void _handleMessage(dynamic data) {
    try {
      print('WebSocket raw: $data');
      final jsonData = jsonDecode(data as String) as Map<String, dynamic>;
      print('WebSocket parsed: $jsonData');
      final response = WsResponse.fromJson(jsonData);

      _messageController.add(response);

      print('WebSocket msg: ${response.type} ${response.status}');
    } catch (e) {
      print('WebSocket parse error: $e');
      print('Raw data: $data');
    }
  }

  void _handleError(Object error) {
    print('WebSocket error: $error');
    _isConnected = false;
    _messageController.addError(NetworkException('WebSocket error: $error'));
  }

  void _handleDone() {
    print('WebSocket: closed');
    _isConnected = false;

    if (_currentToken != null && _currentDeviceId != null) {
      Future.delayed(const Duration(seconds: 5), () {
        if (!_isConnected) {
          print('WebSocket: reconnecting');
          connect(token: _currentToken!, deviceId: _currentDeviceId!);
        }
      });
    }
  }

  @override
  Future<void> disconnect() async {
    try {
      _isConnected = false;
      _currentToken = null;
      _currentDeviceId = null;
      await _channel?.sink.close();
      _channel = null;
      print('WebSocket: disconnected');
    } catch (e) {
      throw NetworkException('Failed to disconnect WebSocket: $e');
    }
  }

  @override
  Future<void> sendMessage(WsMessageRequest message) async {
    if (!_isConnected || _channel == null) {
      throw NetworkException('WebSocket not connected');
    }

    try {
      final jsonMessage = jsonEncode(message.toJson());
      _channel!.sink.add(jsonMessage);
      print('WebSocket: sent');
    } catch (e) {
      throw NetworkException('Failed to send message: $e');
    }
  }

  void dispose() {
    _messageController.close();
    _channel?.sink.close();
  }
}
