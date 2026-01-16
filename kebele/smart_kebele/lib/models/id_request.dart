import 'package:cloud_firestore/cloud_firestore.dart';

class IDRequest {
  final String id; // Firestore document ID (String)
  final String citizenId; // Firestore citizen ID (String)
  final String requestType;
  final List<String> documentPaths;
  final String status;
  final double feeAmount;
  final bool isPaid; // replaced paymentStatus string with boolean
  final String? citizenPhotoPath;
  final DateTime requestDate;
  final DateTime? processedDate;
  final String? adminNotes;
  final String? rejectionReason;

  IDRequest({
    required this.id,
    required this.citizenId,
    required this.requestType,
    required this.documentPaths,
    required this.status,
    required this.feeAmount,
    required this.isPaid,
    this.citizenPhotoPath,
    required this.requestDate,
    this.processedDate,
    this.adminNotes,
    this.rejectionReason,
  });

  // Firestore constructor
  factory IDRequest.fromFirestoreMap(Map<String, dynamic> map, String docId) {
    return IDRequest(
      id: docId,
      citizenId: map['citizenId'] ?? '',
      requestType: map['requestType'] ?? 'new',
      documentPaths: List<String>.from(map['documentPaths'] ?? []),
      status: map['status'] ?? 'pending',
      feeAmount: (map['feeAmount'] ?? 150).toDouble(),
      isPaid: map['isPaid'] ?? false,
      citizenPhotoPath: map['citizenPhotoPath'],
      requestDate: (map['requestDate'] as Timestamp).toDate(),
      processedDate: map['processedDate'] != null
          ? (map['processedDate'] as Timestamp).toDate()
          : null,
      adminNotes: map['adminNotes'],
      rejectionReason: map['rejectionReason'],
    );
  }

  // Convert to Firestore map
  Map<String, dynamic> toFirestoreMap() {
    return {
      'citizenId': citizenId,
      'requestType': requestType,
      'documentPaths': documentPaths,
      'status': status,
      'feeAmount': feeAmount,
      'isPaid': isPaid,
      'citizenPhotoPath': citizenPhotoPath,
      'requestDate': requestDate,
      'processedDate': processedDate,
      'adminNotes': adminNotes,
      'rejectionReason': rejectionReason,
    };
  }

  // SQLite factory (for local database)
  factory IDRequest.fromMap(Map<String, dynamic> map) {
    return IDRequest(
      id: map['id'].toString(),
      citizenId: map['citizen_id'].toString(),
      requestType: map['request_type'] ?? 'new',
      documentPaths: (map['document_paths'] as String?)?.split('|') ?? [],
      status: map['status'] ?? 'pending',
      feeAmount: (map['fee_amount'] as num?)?.toDouble() ?? 150.0,
      isPaid: (map['payment_status'] ?? 'unpaid') == 'paid',
      citizenPhotoPath: map['citizen_photo_path'],
      requestDate: DateTime.parse(
        map['request_date'] ?? DateTime.now().toIso8601String(),
      ),
      processedDate: map['processed_date'] != null
          ? DateTime.parse(map['processed_date'])
          : null,
      adminNotes: map['admin_notes'],
      rejectionReason: map['rejection_reason'],
    );
  }

  // SQLite map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'citizen_id': citizenId,
      'request_type': requestType,
      'document_paths': documentPaths.join('|'),
      'status': status,
      'fee_amount': feeAmount,
      'payment_status': isPaid ? 'paid' : 'unpaid',
      'citizen_photo_path': citizenPhotoPath,
      'request_date': requestDate.toIso8601String(),
      'processed_date': processedDate?.toIso8601String(),
      'admin_notes': adminNotes,
      'rejection_reason': rejectionReason,
    };
  }

  String get formattedRequestDate =>
      '${requestDate.day}/${requestDate.month}/${requestDate.year}';

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
}
