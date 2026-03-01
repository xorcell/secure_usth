import 'dart:convert';
import '../../core/errors/exceptions.dart';
import '../../core/errors/failures.dart';
import '../../core/utils/either.dart';
import '../../domain/repositories/websocket_repository.dart';
import '../datasources/remote/websocket_datasource.dart';
import '../models/websocket/ws_message_request.dart';

class WebSocketRepositoryImpl implements WebSocketRepository {
  final WebSocketDataSource dataSource;

  WebSocketRepositoryImpl({required this.dataSource});

  @override
  Stream<dynamic> get messageStream => dataSource.messageStream;

  @override
  Future<Either<Failure, void>> connect(
    String token,
    String username,
    String deviceId,
  ) async {
    try {
      await dataSource.connect(
        token: token,
        deviceId: deviceId,
      );

      return Right(null);
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Failed to connect WebSocket: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> disconnect() async {
    try {
      await dataSource.disconnect();
      return Right(null);
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Failed to disconnect WebSocket: $e'));
    }
  }

  @override
  Future<Either<Failure, void>> sendMessage(String jsonMessage) async {
    try {
      final messageData = jsonDecode(jsonMessage) as Map<String, dynamic>;
      final wsMessage = WsMessageRequest.fromJson(messageData);
      await dataSource.sendMessage(wsMessage);
      return Right(null);
    } on NetworkException {
      return Left(NetworkFailure());
    } catch (e) {
      return Left(ServerFailure('Failed to send message: $e'));
    }
  }
}
