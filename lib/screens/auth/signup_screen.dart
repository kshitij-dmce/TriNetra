import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:trinetra/screens/auth/login_screen.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _passwordController = TextEditingController();
  final _licenseController = TextEditingController();
  final _cityController = TextEditingController();

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;

  bool _isPasswordVisible = false;
  bool _isLoading = false;
  String _selectedState = 'Select state';

  late AnimationController _animController;

  final List<String> _states = [
    'Select state',
    'Maharashtra',
    'Karnataka',
    'Gujarat',
    'Goa',
    'Tamil Nadu',
    'Telangana',
    'Kerala',
    'Rajasthan',
    'Punjab',
    'Delhi',
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
        vsync: this, duration: const Duration(seconds: 10))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _vehicleController.dispose();
    _passwordController.dispose();
    _licenseController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  // Convert phone → Firebase-compatible synthetic email
  String _phoneToEmail(String phone) {
    final clean = phone.replaceAll(RegExp(r'\D'), '');
    return '$clean@trinetra.app';
  }

  Future<void> _signup() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedState == 'Select state') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select your state'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();
    final vehicle = _vehicleController.text.trim().toUpperCase();
    final license = _licenseController.text.trim();
    final state = _selectedState;
    final city = _cityController.text.trim();
    final emailForAuth = _phoneToEmail(phone);

    try {
      final userCred = await _auth.createUserWithEmailAndPassword(
        email: emailForAuth,
        password: password,
      );

      final uid = userCred.user?.uid;
      if (uid == null) throw Exception("UID missing");

      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'full_name': name,
        'phone': phone,
        'emailForAuth': emailForAuth,
        'vehicle_registration': vehicle,
        'license_number': license,
        'license_image_url': '',
        'state': state,
        'city': city.isEmpty ? 'N/A' : city,
        'role': 'vehicle_owner',
        'created_at': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Account created successfully ✅'),
        backgroundColor: Colors.green,
      ));

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on FirebaseAuthException catch (e) {
      String msg = 'Registration failed';
      if (e.code == 'email-already-in-use') {
        msg = 'An account already exists for this phone number.';
      } else if (e.code == 'weak-password') {
        msg = 'Password is too weak.';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.redAccent),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Unexpected error: $e'),
            backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Validators
  String? _validateName(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Enter full name' : null;

  String? _validatePhone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Enter phone number';
    if (!RegExp(r'^[0-9]{10}$').hasMatch(v.trim())) {
      return 'Enter valid 10-digit phone';
    }
    return null;
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Enter password';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  String? _validateVehicle(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Enter vehicle number' : null;

  String? _validateLicense(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Enter license number' : null;

  @override
  Widget build(BuildContext context) {
    // MATCH LOGIN: fresh gentle gradient, card, orange button, non-green text
     const Color bgStart = Color(0xFFFAFAFA);
    const Color bgEnd = Color(0xFFF2F2FD);
     const Color accent1 = Color(0xFFEABFFF); // Soft purple
     const Color accent2 = Color(0xFFFDE9B3); // Soft yellow
     const Color accentBtn = Color(0xFFF9A684); // Soft orange
     const Color inputFill = Color(0xFFF9F8FF);

    return Scaffold(
      body: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          final t = _animController.value;
          final gradient = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(bgStart, accent1, t)!,
              Color.lerp(bgEnd, accent2, 1 - t)!,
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
                      // Header
                      Column(
                        children: [
                          Container(
                            height: 80,
                            width: 80,
                            decoration: BoxDecoration(
                              color: accent1.withOpacity(0.10),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: accent2.withOpacity(0.70), width: 2),
                            ),
                            child: Icon(Icons.person_add_alt_1,
                                color: accentBtn, size: 38),
                          ),
                          const SizedBox(height: 14),
                          Text("Create Account",
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 26,
                                  color: Colors.black87)),
                          const SizedBox(height: 6),
                          Text("Register as a vehicle owner to continue",
                              style: GoogleFonts.poppins(
                                  color: Colors.black54, fontSize: 14)),
                        ],
                      ),
                      const SizedBox(height: 36),

                      // Glass Card
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: inputFill.withOpacity(0.86),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: accent1.withOpacity(0.2)),
                          boxShadow: [
                            BoxShadow(
                                color: accent1.withOpacity(0.14),
                                blurRadius: 22,
                                offset: const Offset(0, 7))
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              _buildField(
                                  controller: _nameController,
                                  icon: Icons.person_outline,
                                  label: "Full Name",
                                  validator: _validateName),
                              const SizedBox(height: 14),
                              _buildField(
                                  controller: _phoneController,
                                  icon: Icons.phone_android_outlined,
                                  label: "Phone Number",
                                  keyboardType: TextInputType.phone,
                                  validator: _validatePhone),
                              const SizedBox(height: 14),
                              _buildPasswordField(),
                              const SizedBox(height: 14),
                              _buildDropdownState(),
                              const SizedBox(height: 14),
                              _buildField(
                                  controller: _cityController,
                                  icon: Icons.location_city_outlined,
                                  label: "City (optional)"),
                              const SizedBox(height: 14),
                              _buildField(
                                  controller: _vehicleController,
                                  icon: Icons.directions_car_outlined,
                                  label: "Vehicle Registration",
                                  validator: _validateVehicle),
                              const SizedBox(height: 14),
                              _buildField(
                                  controller: _licenseController,
                                  icon: Icons.badge_outlined,
                                  label: "License Number",
                                  validator: _validateLicense),
                              const SizedBox(height: 20),

                              SizedBox(
                                height: 52,
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _signup,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: accentBtn,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(999)),
                                    elevation: 6,
                                  ),
                                  child: _isLoading
                                      ? const CircularProgressIndicator(
                                          color: Colors.white)
                                      : Text("REGISTER",
                                          style: GoogleFonts.poppins(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Footer
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Already have an account? ",
                            style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const LoginScreen())),
                            child: const Text("Log In",
                                style: TextStyle(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.bold)),
                          ),
                        ],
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

  Widget _buildField({
    required TextEditingController controller,
    required IconData icon,
    required String label,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    // MATCH LOGIN: fresh fill, clean borders, soft icon
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType ?? TextInputType.text,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        prefixIcon: Icon(icon, color: Colors.grey),
        labelText: label,
        labelStyle: const TextStyle(color: Colors.black54),
        filled: true,
        fillColor: Colors.white.withOpacity(0.12),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Color(0xFFF9A684).withOpacity(0.55))),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent)),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      ),
    );
  }

  Widget _buildPasswordField() {
    return TextFormField(
      controller: _passwordController,
      validator: _validatePassword,
      obscureText: !_isPasswordVisible,
      style: const TextStyle(color: Colors.black87),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.lock_outline, color: Colors.grey),
        labelText: "Password",
        labelStyle: const TextStyle(color: Colors.black54),
        suffixIcon: IconButton(
          icon: Icon(
              _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
              color: Colors.grey),
          onPressed: () =>
              setState(() => _isPasswordVisible = !_isPasswordVisible),
        ),
        filled: true,
        fillColor: Colors.white.withOpacity(0.12),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                BorderSide(color: Color(0xFFF9A684).withOpacity(0.55))),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Colors.redAccent)),
        contentPadding:
            const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
      ),
    );
  }

  Widget _buildDropdownState() {
    return DropdownButtonFormField<String>(
      dropdownColor: Colors.white,
      value: _selectedState,
      items: _states
          .map((state) => DropdownMenuItem(
              value: state,
              child: Text(state,
                  style: const TextStyle(color: Colors.black87, fontSize: 14))))
          .toList(),
      onChanged: (value) => setState(() => _selectedState = value ?? 'Select'),
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.map_outlined, color: Colors.grey),
        labelText: "State",
        labelStyle: const TextStyle(color: Colors.black54),
        filled: true,
        fillColor: Colors.white.withOpacity(0.12),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide:
                BorderSide(color: Color(0xFFF9A684).withOpacity(0.55))),
      ),
    );
  }
}