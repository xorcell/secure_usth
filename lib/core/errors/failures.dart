abstract class Failure {
  final String message;
  Failure(this.message);
  
  @override
  String toString() => message;
}

class ServerFailure extends Failure {
  ServerFailure(String message) : super(message);
}

class CacheFailure extends Failure {
  CacheFailure() : super('Failed to load cached data');
}

class NetworkFailure extends Failure {
  NetworkFailure() : super('No internet connection');
}

class EncryptionFailure extends Failure {
  EncryptionFailure(String message) : super('Encryption error: $message');
}