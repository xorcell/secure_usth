class Device {
  final String id; 
  final String username; 
  final String publicKey;
  final DateTime registeredAt;

  Device({
    required this.id,
    required this.username,
    required this.publicKey,
    required this.registeredAt,
  });
  
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Device &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
  
  @override
  String toString() => 'Device(id: $id, username: $username)';
}
