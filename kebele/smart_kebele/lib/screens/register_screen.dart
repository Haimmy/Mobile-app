import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_kebele/models/user.dart' as app_user;
import 'package:smart_kebele/screens/login_screen.dart';
import 'package:smart_kebele/screens/citizen_dashboard.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _selectedKebele = 'KBL001';
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final List<String> _kebeleOptions = ['KBL001', 'KBL002', 'KBL003', 'KBL004'];

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      _showSnackBar('Passwords do not match', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Check if email exists in Firestore first
      final existingUser = await FirebaseFirestore.instance
          .collection('users')
          .where('email', isEqualTo: email)
          .get();

      if (existingUser.docs.isNotEmpty) {
        _showSnackBar('Email already registered', Colors.red);
        setState(() => _isLoading = false);
        return;
      }

      // ========== CREATE USER IN FIREBASE AUTH ==========
      final userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final user = userCredential.user!;
      final uid = user.uid; // Get the Firebase Auth UID

      // ========== CREATE USER DOCUMENT IN FIRESTORE ==========
      // USE FIELD NAMES THAT MATCH YOUR USER MODEL: full_name, phone, kebele_id
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'id': uid,
        'full_name': _fullNameController.text.trim(), // Changed from 'fullName'
        'email': email,
        'phone': _phoneController.text.trim(), // Changed from 'phoneNumber'
        'kebele_id': _selectedKebele, // Changed from 'kebeleId'
        'role': 'citizen',
        'password': '', // Empty since using Firebase Auth
        'createdAt': FieldValue.serverTimestamp(),
      });

      // ========== CREATE CITIZEN RECORD ==========
      await FirebaseFirestore.instance.collection('citizens').doc(uid).set({
        'user_id': uid,
        'full_name': _fullNameController.text.trim(),
        'phone': _phoneController.text.trim(),
        'national_id': '',
        'kebele_id': _selectedKebele,
        'address': '',
        'birth_date': DateTime(1990, 1, 1).toIso8601String(),
        'photo_path': null,
        'is_verified': 0,
        'registration_date': DateTime.now().toIso8601String(),
      });

      _showSnackBar('Registration successful!', Colors.green);

      // ========== AUTO-LOGIN AFTER REGISTRATION ==========
      // Auto-sign in the user (already signed in from createUserWithEmailAndPassword)
      // Get user data for navigation
      final userDoc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();

      final userData = userDoc.data()!;

      // Create User object using the CORRECT field names
      final appUser = app_user.User.fromMap({
        'id': uid,
        'full_name': userData['full_name'] ?? '',
        'email': userData['email'] ?? '',
        'phone': userData['phone'] ?? '',
        'kebele_id': userData['kebele_id'] ?? '',
        'role': userData['role'] ?? 'citizen',
      });

      // Navigate to CitizenHome
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CitizenDashboard(user: appUser),
        ),
      );
    } on FirebaseAuthException catch (e) {
      // Handle Firebase Auth errors
      if (e.code == 'weak-password') {
        _showSnackBar('Password is too weak', Colors.red);
      } else if (e.code == 'email-already-in-use') {
        _showSnackBar('Email is already registered', Colors.red);
      } else if (e.code == 'invalid-email') {
        _showSnackBar('Invalid email address', Colors.red);
      } else {
        _showSnackBar('Registration error: ${e.message}', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Registration failed: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Create Account'),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                // Logo/Header
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: const Icon(
                    Icons.person_add,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Create New Account',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fill in your details to register',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 24),

                // Full Name
                TextFormField(
                  controller: _fullNameController,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person),
                  ),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                // Email
                TextFormField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) {
                    if (v!.isEmpty) return 'Required';
                    if (!v.contains('@')) return 'Invalid email';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Phone
                TextFormField(
                  controller: _phoneController,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone),
                    hintText: '+251 9XXXXXXXX',
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (v) {
                    if (v!.isEmpty) return 'Required';
                    if (v.length < 10) return 'Enter valid phone number';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Kebele Dropdown
                DropdownButtonFormField<String>(
                  value: _selectedKebele,
                  decoration: const InputDecoration(
                    labelText: 'Select Kebele',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.location_on),
                  ),
                  items: _kebeleOptions.map((k) {
                    return DropdownMenuItem(
                      value: k,
                      child: Text('Kebele $k'),
                    );
                  }).toList(),
                  onChanged: (v) => setState(() => _selectedKebele = v!),
                  validator: (v) => v == null ? 'Please select a kebele' : null,
                ),
                const SizedBox(height: 16),

                // Password
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    if (v!.isEmpty) return 'Required';
                    if (v.length < 6) return 'Minimum 6 characters required';
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Confirm Password
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureConfirmPassword
                          ? Icons.visibility_off
                          : Icons.visibility),
                      onPressed: () => setState(() =>
                          _obscureConfirmPassword = !_obscureConfirmPassword),
                    ),
                  ),
                  validator: (v) {
                    if (v!.isEmpty) return 'Required';
                    if (v != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // Register Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _register,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1E3A8A),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'CREATE ACCOUNT',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                // Login Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Already have an account?'),
                    TextButton(
                      onPressed: () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                      ),
                      child: const Text(
                        'Sign In',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
