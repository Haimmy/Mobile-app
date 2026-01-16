import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_kebele/models/user.dart';
import 'package:smart_kebele/screens/citizen_dashboard.dart';
import 'package:smart_kebele/screens/admin_dashboard.dart';
import 'package:smart_kebele/screens/register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _googleSignIn = GoogleSignIn(
    clientId:
        '700591612375-8euso1kpj8sk8e7jct8boime24hv1otj.apps.googleusercontent.com',
    scopes: ['email', 'profile'],
  );

  bool _isLoading = false;
  bool _obscurePassword = true;
  String _loginMode = 'citizen'; // 'citizen' or 'admin'

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Quick login buttons for testing
  void _quickLogin(String type) {
    if (type == 'admin') {
      _emailController.text = 'admin@kebele.com';
      _passwordController.text = 'admin123';
      _loginMode = 'admin';
    } else {
      // You'll create this account through registration
      _emailController.text = 'user@test.com';
      _passwordController.text = 'test123';
      _loginMode = 'citizen';
    }
    setState(() {});
  }

  Future<void> _login() async {
    if (_emailController.text.trim().isEmpty ||
        _passwordController.text.isEmpty) {
      _showSnackBar('Please enter email and password', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // IMPORTANT: Use Firebase Authentication for email/password
      final userCredential = await firebase_auth.FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final firebaseUser = userCredential.user!;

      // Get user data from Firestore
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(firebaseUser.uid)
          .get();

      if (!userDoc.exists) {
        _showSnackBar(
            'User account not found. Please register first.', Colors.red);
        await firebase_auth.FirebaseAuth.instance.signOut();
        setState(() => _isLoading = false);
        return;
      }

      final userData = userDoc.data()!;

      // Check role
      if (_loginMode == 'admin' && userData['role'] != 'admin') {
        _showSnackBar(
            'This account does not have admin privileges', Colors.red);
        await firebase_auth.FirebaseAuth.instance.signOut();
        setState(() => _isLoading = false);
        return;
      }

      final user = User(
        id: firebaseUser.uid,
        fullName: userData['fullName'] ?? '',
        email: userData['email'] ?? '',
        phoneNumber: userData['phoneNumber'] ?? '',
        kebeleId: userData['kebeleId'] ?? '',
        role: userData['role'] ?? 'citizen',
      );

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => user.isAdmin
              ? AdminDashboard(user: user)
              : CitizenDashboard(user: user),
        ),
      );

      _showSnackBar('Welcome ${user.fullName}!', Colors.green);
    } on firebase_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _showSnackBar('No account found with this email', Colors.red);
      } else if (e.code == 'wrong-password') {
        _showSnackBar('Incorrect password', Colors.red);
      } else {
        _showSnackBar('Login error: ${e.message}', Colors.red);
      }
    } catch (e) {
      _showSnackBar('Login error: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() => _isLoading = true);

    try {
      // 1. Sign in with Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = firebase_auth.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 2. Sign in to Firebase
      final userCredential = await firebase_auth.FirebaseAuth.instance
          .signInWithCredential(credential);

      final firebaseUser = userCredential.user!;

      User appUser;

      // 3. Check if user document exists - with error handling
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(firebaseUser.uid)
            .get();

        if (userDoc.exists) {
          // Existing user
          appUser = User.fromMap({
            'id': firebaseUser.uid,
            ...userDoc.data()!,
          });
        } else {
          // New Google user - create documents
          appUser = await _createNewGoogleUser(firebaseUser);
        }
      } catch (e) {
        // If permission error, create user documents
        print('Permission error: $e - Creating new user');
        appUser = await _createNewGoogleUser(firebaseUser);
      }

      if (!mounted) return;

      // 4. Navigate to home
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => CitizenDashboard(user: appUser),
        ),
      );

      _showSnackBar('Welcome ${appUser.fullName}!', Colors.green);
    } catch (e) {
      print('Google Sign-In Error: $e');
      _showSnackBar('Sign-in failed: ${e.toString()}', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<User> _createNewGoogleUser(firebase_auth.User firebaseUser) async {
    final userData = {
      'fullName': firebaseUser.displayName ?? 'User',
      'email': firebaseUser.email!,
      'phoneNumber': firebaseUser.phoneNumber ?? '',
      'kebeleId': 'KBL001',
      'role': 'citizen',
      'password': '', // Empty for Google users
      'createdAt': FieldValue.serverTimestamp(),
    };

    // Create user document - this should succeed with our fixed rules
    await FirebaseFirestore.instance
        .collection('users')
        .doc(firebaseUser.uid)
        .set(userData);

    // Create citizen record
    final citizenData = {
      'user_id': firebaseUser.uid,
      'full_name': firebaseUser.displayName ?? 'User',
      'phone': firebaseUser.phoneNumber ?? '',
      'national_id': '',
      'kebele_id': 'KBL001',
      'address': '',
      'birth_date': DateTime(1990, 1, 1).toIso8601String(),
      'photo_path': firebaseUser.photoURL,
      'is_verified': 0,
      'registration_date': DateTime.now().toIso8601String(),
    };

    await FirebaseFirestore.instance
        .collection('citizens')
        .doc(firebaseUser.uid)
        .set(citizenData);

    return User(
      id: firebaseUser.uid,
      fullName: firebaseUser.displayName ?? 'User',
      email: firebaseUser.email!,
      phoneNumber: firebaseUser.phoneNumber ?? '',
      kebeleId: 'KBL001',
      role: 'citizen',
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Logo
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E3A8A),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: const Icon(
                    Icons.fingerprint,
                    size: 50,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 24),

                const Text(
                  'SMART KEBELE',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'ID Registration System',
                  style: TextStyle(color: Colors.grey, fontSize: 14),
                ),
                const SizedBox(height: 32),

                // Login Mode Selection
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _loginMode = 'citizen'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _loginMode == 'citizen'
                                  ? const Color(0xFF1E3A8A)
                                  : const Color.fromARGB(0, 0, 0, 0),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.person,
                                  color: _loginMode == 'citizen'
                                      ? Colors.white
                                      : Colors.grey,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Citizen',
                                  style: TextStyle(
                                    color: _loginMode == 'citizen'
                                        ? Colors.white
                                        : Colors.grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _loginMode = 'admin'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _loginMode == 'admin'
                                  ? const Color(0xFF1E3A8A)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.admin_panel_settings,
                                  color: _loginMode == 'admin'
                                      ? Colors.white
                                      : Colors.grey,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'Admin',
                                  style: TextStyle(
                                    color: _loginMode == 'admin'
                                        ? Colors.white
                                        : Colors.grey,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Quick Test Buttons (Remove in production)
                if (_loginMode == 'admin')
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.amber[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.amber),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '🔑 Admin Test Credentials',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Email: admin@kebele.com\nPassword: admin123',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        ElevatedButton.icon(
                          onPressed: () => _quickLogin('admin'),
                          icon: const Icon(Icons.bolt, size: 16),
                          label: const Text('Auto-Fill'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber,
                            foregroundColor: Colors.black,
                            minimumSize: const Size(0, 36),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Email Field
                TextField(
                  controller: _emailController,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.email),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),

                // Password Field
                TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Login Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0B3D91),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 3,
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
                            'Login',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),

                // Divider
                const Row(
                  children: [
                    Expanded(child: Divider()),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Text('OR'),
                    ),
                    Expanded(child: Divider()),
                  ],
                ),
                const SizedBox(height: 16),

                // Google Sign-In Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: _isLoading ? null : _signInWithGoogle,
                    icon: Image.asset(
                      'assets/google_logo.png',
                      height: 24,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.g_mobiledata,
                        size: 24,
                      ),
                    ),
                    label: const Text('Sign in with Google'),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.grey[300]!),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Register Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account?"),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const RegisterScreen(),
                        ),
                      ),
                      child: const Text(
                        'Create Account',
                        style: TextStyle(
                          color: Color(0xFF1E3A8A),
                          fontWeight: FontWeight.bold,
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
