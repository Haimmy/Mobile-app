import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> createAdminUser() async {
  final firestore = FirebaseFirestore.instance;

  // Create admin user
  final adminRef = await firestore.collection('users').add({
    'fullName': 'Admin User',
    'email': 'admin@kebele.com',
    'phoneNumber': '+251911000000',
    'kebeleId': 'KBL001',
    'role': 'admin',
    'password': 'admin123',
    'googleSignIn': false,
    'city': 'Addis Ababa',
    'createdAt': FieldValue.serverTimestamp(),
  });

  print('✅ Admin user created with ID: ${adminRef.id}');
  print('📧 Email: admin@kebele.com');
  print('🔑 Password: admin123');
}
