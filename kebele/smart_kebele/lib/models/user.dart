class User {
  final String id;
  final String fullName;
  final String email;
  final String phoneNumber;
  final String kebeleId;
  final String role;

  User({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phoneNumber,
    required this.kebeleId,
    required this.role,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id']?.toString() ?? '',
      // Map Firestore fields to constructor parameters
      fullName: map['full_name'] ?? map['fullName'] ?? '',
      email: map['email'] ?? '',
      phoneNumber: map['phone'] ?? map['phoneNumber'] ?? '',
      kebeleId: map['kebele_id'] ?? map['kebeleId'] ?? '',
      role: map['role'] ?? 'citizen',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'phone': phoneNumber,
      'kebele_id': kebeleId,
      'role': role,
    };
  }
}
