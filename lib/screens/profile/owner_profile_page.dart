import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class OwnerProfilePage extends StatefulWidget {
  const OwnerProfilePage({super.key});

  @override
  _OwnerProfilePageState createState() => _OwnerProfilePageState();
}

class _OwnerProfilePageState extends State<OwnerProfilePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final _nameController = TextEditingController();
  final _vehicleController = TextEditingController();
  final _licenseController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();

  bool _isEditing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    final doc = await _firestore.collection('users').doc(uid).get();
    if (doc.exists) {
      final data = doc.data()!;
      _nameController.text = data['full_name'] ?? '';
      _vehicleController.text = data['vehicle_registration'] ?? '';
      _licenseController.text = data['license_number'] ?? '';
      _cityController.text = data['city'] ?? '';
      _stateController.text = data['state'] ?? '';
      setState(() {});
    }
  }

  Future<void> _saveChanges() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isLoading = true);

    await _firestore.collection('users').doc(uid).update({
      'full_name': _nameController.text.trim(),
      'vehicle_registration': _vehicleController.text.trim().toUpperCase(),
      'license_number': _licenseController.text.trim(),
      'city': _cityController.text.trim(),
      'state': _stateController.text.trim(),
    });

    setState(() {
      _isEditing = false;
      _isLoading = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text('Profile updated successfully ✅'),
      backgroundColor: Colors.green,
    ));
  }

  @override
  Widget build(BuildContext context) {
    // Consistent colors with dashboard
    const Color purpleSoft = Color(0xFFEEDFFD);
    const Color deepPurple = Color(0xFFB07ED6);
    const Color redAccent = Color(0xFFCA445B);
    const Color pageBg = Color(0xFFF9F7FB);

    return Scaffold(
      backgroundColor: pageBg,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text("Profile",
            style: GoogleFonts.poppins(
                color: deepPurple,
                fontSize: 22,
                fontWeight: FontWeight.bold)),
        elevation: 1,
        iconTheme: IconThemeData(color: deepPurple),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.save : Icons.edit, color: deepPurple),
            onPressed: _isEditing
                ? _saveChanges
                : () => setState(() => _isEditing = true),
          ),
        ],
      ),
      body: Container(
        color: pageBg,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Colors.deepOrange))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Pic
                    Center(
                      child: CircleAvatar(
                        radius: 43,
                        backgroundColor: purpleSoft,
                        child: Icon(Icons.person_rounded, color: deepPurple, size: 55),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text("Account Details",
                        style: GoogleFonts.poppins(
                            color: deepPurple,
                            fontSize: 19,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 18),
                    _buildField("Full Name", _nameController),
                    _buildField("Vehicle No", _vehicleController),
                    _buildField("License No", _licenseController),
                    _buildField("City", _cityController),
                    _buildField("State", _stateController),

                    const SizedBox(height: 28),

                    // Safety Guide
                    Text("Safety Guide",
                        style: GoogleFonts.poppins(
                            color: redAccent,
                            fontWeight: FontWeight.w600,
                            fontSize: 18)),
                    const SizedBox(height: 8),
                    _buildSafetyCard(),

                    const SizedBox(height: 24),
                    // Emergency/SOS Button
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          showDialog(
                              context: context,
                              builder: (_) => AlertDialog(
                                    backgroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18)),
                                    title: const Text("Emergency Help"),
                                    content: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.sos,
                                            color: Color(0xFFCA445B), size: 40),
                                        const SizedBox(height: 12),
                                        Text(
                                          "For emergencies, call local helpline:",
                                          style: GoogleFonts.poppins(
                                              fontWeight: FontWeight.w500,
                                              fontSize: 15),
                                          textAlign: TextAlign.center,
                                        ),
                                        Text(
                                          "Police: 100, Ambulance: 102, Road Help: 1073",
                                          style: GoogleFonts.poppins(
                                              fontSize: 14, color: deepPurple),
                                          textAlign: TextAlign.center,
                                        ),
                                      ],
                                    ),
                                    actions: [
                                      TextButton(
                                        style: TextButton.styleFrom(
                                          foregroundColor: Colors.white,
                                          backgroundColor: redAccent,
                                        ),
                                        onPressed: () => Navigator.pop(context),
                                        child: const Text("Close"),
                                      ),
                                    ],
                                  ));
                        },
                        icon: const Icon(Icons.sos, color: Colors.white),
                        label: Text("EMERGENCY",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                fontSize: 15)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: redAccent,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 36, vertical: 12),
                          elevation: 6,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          if (!mounted) return;
                          Navigator.pushNamedAndRemoveUntil(
                              context, '/', (route) => false);
                        },
                        icon: const Icon(Icons.logout, color: Colors.white),
                        label: Text("Logout",
                            style: GoogleFonts.poppins(
                                color: Colors.white, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 28, vertical: 11),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(22))),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildField(String label, TextEditingController controller) {
    const Color deepPurple = Color(0xFFB07ED6);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14.0),
      child: TextFormField(
        controller: controller,
        enabled: _isEditing,
        style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w500),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: GoogleFonts.poppins(color: deepPurple),
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: deepPurple.withOpacity(0.09))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: deepPurple.withOpacity(0.45))),
        ),
      ),
    );
  }

  Widget _buildSafetyCard() {
    const Color safePurple = Color(0xFFEEDFFD);
    const Color safeAccent = Color(0xFFCA445B);
    const Color darkText = Color(0xFF54377A);

    final tips = [
      "Always wear seatbelts and ensure all passengers do the same.",
      "Never use your phone while driving. Use hands-free if urgent.",
      "Obey speed limits & slow down for weather, traffic, and roadworks.",
      "Take rest breaks—avoid driving when tired.",
      "Report any hazards, accidents, or potholes using the app.",
      "Check insurance and PUC before a trip.",
      "Never drive under the influence of alcohol, drugs, or medication.",
      "Keep a first aid kit, water and flashlight in your car.",
      "Use the SOS button below if you need help.",
    ];

    final icons = [
      Icons.airline_seat_recline_extra, // Seatbelt
      Icons.phone_disabled, // Phone
      Icons.speed, // Speed
      Icons.bed, // Rest
      Icons.report_problem, // Report
      Icons.verified, // Insurance
      Icons.no_drinks, // No alcohol
      Icons.medical_services, // First aid
      Icons.sos, // SOS
    ];

    return Container(
      decoration: BoxDecoration(
        color: safePurple,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.deepOrange.withOpacity(0.04),
            blurRadius: 11,
            offset: const Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 0),
      child: Column(
        children: List.generate(tips.length, (i) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 13),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: safeAccent.withOpacity(0.17),
                  foregroundColor: safeAccent,
                  radius: 16,
                  child: Icon(icons[i], size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tips[i],
                    style: GoogleFonts.poppins(
                      color: darkText,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}