import 'package:usth_secure/domain/entities/user.dart';

class AuthResponseModel {
  final String token;
  final String username; // Pas de userId

  AuthResponseModel({
    required this.token,
    required this.username,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    return AuthResponseModel(
      token: json['token'] as String,
      username: json['username'] as String,
    );
  }

  User toEntity() {
    return User(username: username);
  }
  
  @override
  String toString() => 'AuthResponseModel(username: $username)';
}