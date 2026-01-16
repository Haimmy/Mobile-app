import 'package:cloud_firestore/cloud_firestore.dart';

class House {
  final String id;
  final String ownerId;
  final String ownerName;
  final String address;
  final String city;
  final String kebeleId;
  final String? housePlanUrl;
  final double? area;
  final int? rooms;
  final DateTime registrationDate;

  House({
    required this.id,
    required this.ownerId,
    required this.ownerName,
    required this.address,
    required this.city,
    required this.kebeleId,
    this.housePlanUrl,
    this.area,
    this.rooms,
    required this.registrationDate,
  });

  factory House.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return House(
      id: doc.id,
      ownerId: data['ownerId'] ?? '',
      ownerName: data['ownerName'] ?? '',
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      kebeleId: data['kebeleId'] ?? '',
      housePlanUrl: data['housePlanUrl'],
      area: data['area']?.toDouble(),
      rooms: data['rooms'],
      registrationDate: (data['registrationDate'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ownerId': ownerId,
      'ownerName': ownerName,
      'address': address,
      'city': city,
      'kebeleId': kebeleId,
      'housePlanUrl': housePlanUrl,
      'area': area,
      'rooms': rooms,
      'registrationDate': registrationDate,
    };
  }
}
