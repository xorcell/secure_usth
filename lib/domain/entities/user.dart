class User {
  final String username;

  User({
    required this.username,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User &&
          runtimeType == other.runtimeType &&
  
          username == other.username;

  @override
  int get hashCode => username.hashCode;

  @override
  String toString() => 'User(username: $username)';
}