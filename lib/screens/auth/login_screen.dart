import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trinetra/screens/auth/signup_screen.dart';
import 'package:trinetra/screens/auth/temp_user_login.dart';
import 'package:trinetra/screens/dashboard/owner_dashboard.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  late AnimationController _animController;

  static const Color _bgStart = Color(0xFFFAFAFA);
  static const Color _bgEnd = Color(0xFFF2F2FD);
  static const Color _accent1 = Color(0xFFEABFFF); // Soft purple
  static const Color _accent2 = Color(0xFFFDE9B3); // Soft yellow
  static const Color _accentBtn = Color(0xFFF9A684); // Soft orange
  static const Color _inputFill = Color(0xFFF9F8FF);

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ---------------------- LOGIN LOGIC ---------------------- //
  Future<void> _performLogin() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();
    final email = "$phone@trinetra.app";

    try {
      final userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      final uid = userCredential.user?.uid;
      if (uid == null) throw Exception("Invalid user");

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();

      if (!doc.exists) throw Exception("User not found in database");

      final data = doc.data()!;
      final role = data['role'] ?? '';

      if (role == 'vehicle_owner') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const OwnerDashboard()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Access restricted to vehicle owners only'),
          backgroundColor: Colors.orange,
        ));
      }
    } on FirebaseAuthException catch (e) {
      String msg = 'Login failed';
      if (e.code == 'user-not-found') msg = 'No user found with this phone';
      if (e.code == 'wrong-password') msg = 'Incorrect password';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String? _validatePhone(String? value) {
    if (value == null || value.isEmpty) return 'Enter phone number';
    if (!RegExp(r'^[0-9]{10}$').hasMatch(value)) {
      return 'Enter valid 10-digit phone';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Enter password';
    if (value.length < 6) return 'Password too short';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          final t = _animController.value;
          final gradient = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(_bgStart, _accent1, t)!,
              Color.lerp(_bgEnd, _accent2, 1 - t)!,
            ],
          );

          return Container(
            decoration: BoxDecoration(gradient: gradient),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Hero(
                        tag: 'logo',
                        child: Column(
                          children: [
                            Container(
                              height: 80,
                              width: 80,
                              decoration: BoxDecoration(
                                color: _accent1.withOpacity(0.10),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: _accent2.withOpacity(0.70),
                                  width: 2,
                                ),
                              ),
                              child: Icon(Icons.shield_rounded,
                                  color: _accentBtn, size: 38),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              "TriNetra",
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 28,
                                color: Colors.black87,
                              ),
                            ),
                            Text(
                              "Road Safety & Hazard Analytics",
                              style: GoogleFonts.poppins(
                                color: Colors.black54,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 36),

                      Container(
                        padding: const EdgeInsets.all(26),
                        decoration: BoxDecoration(
                          color: _inputFill.withOpacity(0.76),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: _accent1.withOpacity(0.24)),
                          boxShadow: [
                            BoxShadow(
                              color: _accent1.withOpacity(0.14),
                              blurRadius: 24,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text("Welcome Back",
                                  style: GoogleFonts.poppins(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.black87
                                      ), textAlign : TextAlign.center,),
                                      
                              const SizedBox(height: 8),
                              Text("Login with your vehicle owner credentials",
                                  style: GoogleFonts.poppins(
                                      color: Colors.black54, fontSize: 12)),
                              const SizedBox(height: 24),

                              TextFormField(
                                controller: _phoneController,
                                validator: _validatePhone,
                                keyboardType: TextInputType.phone,
                                style: TextStyle(color: const Color.fromARGB(255, 0, 0, 0)),
                                decoration: _inputDecoration(
                                  icon: Icons.phone_android_outlined,
                                  label: "Phone Number",
                                ),
                              ),
                              const SizedBox(height: 18),
                              TextFormField(
                                controller: _passwordController,
                                validator: _validatePassword,
                                obscureText: !_isPasswordVisible,
                                style: TextStyle(color: const Color.fromARGB(255, 0, 0, 0)),
                                decoration: _inputDecoration(
                                  icon: Icons.lock_outline,
                                  label: "Password",
                                  suffix: IconButton(
                                    icon: Icon(
                                      _isPasswordVisible
                                          ? Icons.visibility_off
                                          : Icons.visibility,
                                      color: const Color.fromARGB(255, 11, 10, 10),
                                    ),
                                    onPressed: () => setState(() =>
                                        _isPasswordVisible = !_isPasswordVisible),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed:
                                      _isLoading ? null : () => _performLogin(),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _accentBtn,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(999)),
                                    elevation: 5,
                                  ),
                                  child: _isLoading
                                      ? const CircularProgressIndicator(
                                          color: Colors.white)
                                      : Text("LOGIN",
                                          style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold)),
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Create Account button - navigates to signup page (and returns to this on login!)
                              TextButton.icon(
                                onPressed: () {
                                  Navigator.push(
                                         context,
                                         MaterialPageRoute(builder: (_) => SignupScreen()),
                                  );
                                },
                                icon: const Icon(Icons.person_add_alt_1,
                                    color: Colors.black87),
                                label: Text("Create New Account",
                                    style: GoogleFonts.poppins(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w600)),
                                style: TextButton.styleFrom(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ),
                              ),

                              TextButton.icon(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => TempUserLoginScreen()),
    );
  },
  icon: const Icon(Icons.lock_clock, color: Colors.deepPurple),
  label: Text("Temporary User Sign-In",
      style: GoogleFonts.poppins(
          color: Colors.deepPurple,
          fontWeight: FontWeight.w600)),
  style: TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(vertical: 12),
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12)),
  ),
),

                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),
                      Text(
                        "By continuing, you accept Terms & Privacy Policy",
                        style: GoogleFonts.poppins(
                            color: const Color.fromARGB(255, 9, 4, 4), fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  InputDecoration _inputDecoration({
    required IconData icon,
    required String label,
    Widget? suffix,
  }) {
    return InputDecoration(
      prefixIcon: Icon(icon, color: Colors.grey),
      suffixIcon: suffix,
      labelText: label,
      labelStyle: const TextStyle(color: Colors.black54),
      filled: true,
      fillColor: Colors.white.withOpacity(0.12),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: const Color.fromARGB(255, 0, 0, 0))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: _accentBtn.withOpacity(0.55))),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent)),
      contentPadding:
          const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
    );
  }
}