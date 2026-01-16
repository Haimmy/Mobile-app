import 'package:cloud_firestore/cloud_firestore.dart';

class AdminSetup {
  static Future<void> createAdminAccount() async {
    final firestore = FirebaseFirestore.instance;

    // Check if admin exists
    final adminCheck = await firestore
        .collection('users')
        .where('email', isEqualTo: 'admin@kebele.com')
        .get();

    if (adminCheck.docs.isEmpty) {
      // Create admin user
      final adminRef = firestore.collection('users').doc();
      await adminRef.set({
        'fullName': 'System Administrator',
        'email': 'admin@kebele.com',
        'phoneNumber': '+251911000000',
        'kebeleId': 'ADMIN',
        'role': 'admin',
        'password': 'admin123',
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ Admin account created successfully!');
      print('Email: admin@kebele.com');
      print('Password: admin123');
    }
  }
}
