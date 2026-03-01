import 'package:usth_secure/core/errors/failures.dart';
import 'package:usth_secure/core/utils/either.dart';

abstract class WebSocketRepository {
  Stream<dynamic> get messageStream;
  Future<Either<Failure, void>> connect(String token, String username, String deviceId);
  Future<Either<Failure, void>> disconnect();
  Future<Either<Failure, void>> sendMessage(String jsonMessage);
}