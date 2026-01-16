import 'package:cloud_firestore/cloud_firestore.dart';

class Citizen {
  final String? id; // Firestore document ID (nullable for SQLite)
  final dynamic userId; // int for SQLite, String for Firestore
  final String fullName;
  final String phone;
  final String nationalId;
  final String kebeleId;
  final String address;
  final DateTime birthDate;
  final String? photoPath;
  final bool isVerified;
  final DateTime registrationDate;

  Citizen({
    this.id,
    required this.userId,
    required this.fullName,
    required this.phone,
    required this.nationalId,
    required this.kebeleId,
    required this.address,
    required this.birthDate,
    this.photoPath,
    required this.isVerified,
    required this.registrationDate,
  });

  /// For SQLite
  factory Citizen.fromMap(Map<String, dynamic> map) {
    return Citizen(
      id: map['id']?.toString(),
      userId: map['user_id'],
      fullName: map['full_name'] ?? '',
      phone: map['phone'] ?? '',
      nationalId: map['national_id'] ?? '',
      kebeleId: map['kebele_id'] ?? '',
      address: map['address'] ?? '',
      birthDate: DateTime.parse(map['birth_date'] ?? '1990-01-01'),
      photoPath: map['photo_path'],
      isVerified: map['is_verified'] == 1,
      registrationDate: DateTime.parse(
        map['registration_date'] ?? DateTime.now().toIso8601String(),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'full_name': fullName,
      'phone': phone,
      'national_id': nationalId,
      'kebele_id': kebeleId,
      'address': address,
      'birth_date': birthDate.toIso8601String(),
      'photo_path': photoPath,
      'is_verified': isVerified ? 1 : 0,
      'registration_date': registrationDate.toIso8601String(),
    };
  }

  /// For Firestore
  factory Citizen.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Citizen(
      id: doc.id,
      userId: data['userId'], // This can be String (Firestore) or int (SQLite)
      fullName: data['fullName'] ?? '',
      phone: data['phone'] ?? '',
      nationalId: data['nationalId'] ?? '',
      kebeleId: data['kebeleId'] ?? '',
      address: data['address'] ?? '',
      birthDate: (data['birthDate'] as Timestamp).toDate(),
      photoPath: data['photoPath'],
      isVerified: data['isVerified'] ?? false,
      registrationDate: (data['registrationDate'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'fullName': fullName,
      'phone': phone,
      'nationalId': nationalId,
      'kebeleId': kebeleId,
      'address': address,
      'birthDate': birthDate,
      'photoPath': photoPath,
      'isVerified': isVerified,
      'registrationDate': registrationDate,
    };
  }

  bool get canRequestID => isVerified;
}
