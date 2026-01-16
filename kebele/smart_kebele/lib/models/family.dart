import 'package:cloud_firestore/cloud_firestore.dart';

class Family {
  final String id;
  final String? fatherId;
  final String? motherId;
  final List<String> childrenIds;
  final String fatherName;
  final String motherName;
  final List<String> childrenNames;
  final DateTime createdAt;

  Family({
    required this.id,
    this.fatherId,
    this.motherId,
    required this.childrenIds,
    required this.fatherName,
    required this.motherName,
    required this.childrenNames,
    required this.createdAt,
  });

  factory Family.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Family(
      id: doc.id,
      fatherId: data['fatherId'],
      motherId: data['motherId'],
      childrenIds: List<String>.from(data['childrenIds'] ?? []),
      fatherName: data['fatherName'] ?? '',
      motherName: data['motherName'] ?? '',
      childrenNames: List<String>.from(data['childrenNames'] ?? []),
      createdAt: (data['createdAt'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'fatherId': fatherId,
      'motherId': motherId,
      'childrenIds': childrenIds,
      'fatherName': fatherName,
      'motherName': motherName,
      'childrenNames': childrenNames,
      'createdAt': createdAt,
    };
  }
}
