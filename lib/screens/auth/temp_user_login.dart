import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:trinetra/screens/dashboard/temp_dashboard.dart'; // ✅ Import your TempDashboard

class TempUserLoginScreen extends StatefulWidget {
  const TempUserLoginScreen({super.key});

  @override
  State<TempUserLoginScreen> createState() => _TempUserLoginScreenState();
}

class _TempUserLoginScreenState extends State<TempUserLoginScreen> {
  final TextEditingController _tempCodeController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  bool _loading = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void dispose() {
    _tempCodeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _loginUser() async {
    final tempCode = _tempCodeController.text.trim();
    final phone = _phoneController.text.trim();

    // ✅ Validation
    if (tempCode.length != 12) {
      _showError("Temporary code must be 12 digits.");
      return;
    }
    if (phone.length != 10 || int.tryParse(phone) == null) {
      _showError("Enter a valid 10-digit phone number.");
      return;
    }

    setState(() => _loading = true);

    try {
      // ✅ Check Firestore for matching active temp user
      final query = await _firestore
          .collection('temp_access_codes')
          .where('code', isEqualTo: tempCode)
          .where('phone', isEqualTo: phone)
          .where('status', isEqualTo: 'active')
          .get();

      if (query.docs.isEmpty) {
        _showError("Invalid credentials or expired access.");
        setState(() => _loading = false);
        return;
      }

      final doc = query.docs.first;
      final expiry = (doc['expiry_at'] as Timestamp).toDate();

      if (DateTime.now().isAfter(expiry)) {
        _showError("This temporary access has expired.");
        setState(() => _loading = false);
        return;
      }

      // ✅ Login successful
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Login successful!"),
          backgroundColor: Colors.green,
        ),
      );

      // ✅ Navigate directly to the dashboard (no route names)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => TempDashboard(
            phone: phone,
            code: tempCode,
          ),
        ),
      );
    } catch (e) {
      _showError("Something went wrong: $e");
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FB),
      appBar: AppBar(
        title: Text(
          "Temporary User Login",
          style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold, color: Colors.deepOrange),
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.deepOrange),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("Enter Your Temporary Access Details",
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 22,
                    color: Colors.deepOrange[800],
                  )),
              const SizedBox(height: 25),

              // TEMP CODE FIELD
              _buildInputField(
                controller: _tempCodeController,
                label: "12-digit Temporary Code",
                icon: Icons.vpn_key_rounded,
                maxLength: 12,
              ),

              const SizedBox(height: 16),

              // PHONE FIELD
              _buildInputField(
                controller: _phoneController,
                label: "Phone Number (10 digits)",
                icon: Icons.phone_android_rounded,
                maxLength: 10,
              ),

              const SizedBox(height: 28),

              _buildActionButton(
                label: "Login",
                icon: Icons.login_rounded,
                color: Colors.deepOrange,
                onPressed: _loading ? null : _loginUser,
              ),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: CircularProgressIndicator(color: Colors.deepOrange),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required int maxLength,
  }) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      maxLength: maxLength,
      style: GoogleFonts.poppins(
        color: Colors.deepPurple,
        fontWeight: FontWeight.w600,
        fontSize: 15,
      ),
      decoration: InputDecoration(
        counterText: "",
        labelText: label,
        prefixIcon: Icon(icon, color: Colors.deepOrange[400]),
        labelStyle: GoogleFonts.poppins(color: Colors.deepOrange[800]),
        filled: true,
        fillColor: Colors.white,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: Colors.deepOrange.shade100),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.deepOrange),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          elevation: 6,
        ),
        icon: Icon(icon, color: Colors.white),
        label: Text(
          label,
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
        ),
        onPressed: onPressed,
      ),
    );
  }
}
