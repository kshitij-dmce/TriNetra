import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const Color _bgStart = Color(0xFFFAFAFA);
const Color _bgEnd = Color(0xFFF2F2FD);
const Color _accent1 = Color(0xFFEABFFF);
const Color _accent2 = Color(0xFFFDE9B3);
const Color _accentBtn = Color(0xFFF9A684);
const Color _inputFill = Color(0xFFF9F8FF);

class TempCodeScreen extends StatefulWidget {
  const TempCodeScreen({super.key});

  @override
  State<TempCodeScreen> createState() => _TempCodeScreenState();
}

class _TempCodeScreenState extends State<TempCodeScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController(); // ✅ New phone controller
  int _viabilityDays = 1;
  bool _isLoading = false;
  late AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(vsync: this, duration: const Duration(seconds: 8))
          ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _animController.dispose();
    super.dispose();
  }

  String _generate12DigitCode() {
    final rand = Random.secure();
    return List.generate(12, (_) => rand.nextInt(10)).join();
  }

  Future<void> _generateCode() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final code = _generate12DigitCode();
    final now = DateTime.now();
    final expiry = now.add(Duration(days: _viabilityDays));
    final driverName = _nameController.text.trim();
    final driverPhone = _phoneController.text.trim();

    try {
      await FirebaseFirestore.instance.collection('temp_access_codes').add({
        'driver_name': driverName,
        'phone': driverPhone, // ✅ new field
        'code': code,
        'created_at': now,
        'expiry_at': expiry,
        'status': 'active',
        'created_by': FirebaseAuth.instance.currentUser?.uid ?? "",
      });

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text("✅ Code Generated Successfully"),
          content: SelectableText(
            code,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              letterSpacing: 2,
              color: Colors.deepOrange,
              fontWeight: FontWeight.bold,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("OK"),
            ),
          ],
        ),
      );
      _formKey.currentState?.reset();
      _nameController.clear();
      _phoneController.clear();
      setState(() => _viabilityDays = 1);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deactivateCode(String id) async {
    await FirebaseFirestore.instance
        .collection('temp_access_codes')
        .doc(id)
        .update({'status': 'deactivated'});
  }

  Future<void> _activateCode(String id) async {
    await FirebaseFirestore.instance
        .collection('temp_access_codes')
        .doc(id)
        .update({'status': 'active'});
  }

  Future<void> _deleteCode(String id) async {
    await FirebaseFirestore.instance
        .collection('temp_access_codes')
        .doc(id)
        .delete();
  }

  String _formatDate(dynamic ts) {
    if (ts == null) return "-";
    DateTime dt = ts is Timestamp ? ts.toDate() : (ts as DateTime);
    return "${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}";
  }

  @override
  Widget build(BuildContext context) {
    final t = _animController.value;
    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color.lerp(_bgStart, _accent1, t)!,
        Color.lerp(_bgEnd, _accent2, 1 - t)!,
      ],
    );

    final codesStream = FirebaseFirestore.instance
        .collection('temp_access_codes')
        .orderBy('created_at', descending: true)
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: Text("Temporary Access",
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w700,
              color: Colors.deepOrange.shade800,
            )),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.deepOrange.shade800),
      ),
      body: AnimatedBuilder(
        animation: _animController,
        builder: (context, _) => Container(
          decoration: BoxDecoration(gradient: gradient),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildGenerateCard(),
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.only(left: 4.0, bottom: 6),
                    child: Text(
                      "Generated Codes History",
                      style: GoogleFonts.poppins(
                          fontSize: 20,
                          color: Colors.deepOrange.shade800,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  StreamBuilder<QuerySnapshot>(
                    stream: codesStream,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                            child: Padding(
                                padding: EdgeInsets.all(28),
                                child: CircularProgressIndicator()));
                      }

                      if (snapshot.hasError) {
                        return _buildErrorCard(snapshot.error.toString());
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return _buildEmptyState();
                      }

                      final docs = snapshot.data!.docs;
                      return Column(
                        children: List.generate(
                          docs.length,
                          (i) {
                            final d = docs[i].data() as Map<String, dynamic>;
                            return _buildAccessTile(docs[i].id, d);
                          },
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 38),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGenerateCard() => Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        elevation: 7,
        color: _inputFill.withOpacity(0.98),
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                Text(
                  "Generate a Temporary Access Code",
                  style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepOrange.shade800),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  decoration:
                      _inputDecoration("Driver Name", Icons.person_outline_rounded),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? "Enter driver name" : null,
                ),
                const SizedBox(height: 14),
                // ✅ New Phone Number Field
                TextFormField(
                  controller: _phoneController,
                  decoration: _inputDecoration(
                      "Driver Phone (10 digits)", Icons.phone_android),
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return "Enter phone number";
                    }
                    if (!RegExp(r'^\d{10}$').hasMatch(v.trim())) {
                      return "Enter a valid 10-digit number";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<int>(
                  value: _viabilityDays,
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1 Day')),
                    DropdownMenuItem(value: 7, child: Text('7 Days')),
                    DropdownMenuItem(value: 30, child: Text('30 Days')),
                    DropdownMenuItem(value: 90, child: Text('90 Days')),
                    DropdownMenuItem(value: 365, child: Text('365 Days')),
                  ],
                  onChanged: (v) => setState(() => _viabilityDays = v ?? 1),
                  decoration:
                      _inputDecoration("Code Validity", Icons.timelapse_rounded),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 49,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.lock_clock_rounded),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _accentBtn,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18)),
                    ),
                    label: _isLoading
                        ? const SizedBox(
                            height: 21,
                            width: 21,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2.5))
                        : Text("Generate Code",
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                    onPressed: _isLoading ? null : _generateCode,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _buildAccessTile(String id, Map<String, dynamic> d) {
    final status = (d['status'] ?? '-').toString();
    final name = d['driver_name'] ?? '-';
    final phone = d['phone'] ?? '-'; // ✅ show phone
    final code = d['code'] ?? '-';
    final expiry = _formatDate(d['expiry_at']);
    final badgeColor = status == "active"
        ? Colors.green[700]
        : status == "deactivated"
            ? Colors.orange[700]
            : Colors.red[700];

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Card(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                CircleAvatar(
                  backgroundColor: badgeColor?.withOpacity(0.15),
                  radius: 27,
                  child: Icon(Icons.person_pin_circle,
                      size: 32, color: badgeColor),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w700, fontSize: 17),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (status == "active"
                                      ? Colors.green
                                      : status == "deactivated"
                                          ? Colors.orange
                                          : Colors.red)
                                  .withOpacity(0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              status.toUpperCase(),
                              style: TextStyle(
                                  color: status == "active"
                                      ? Colors.green[700]
                                      : status == "deactivated"
                                          ? Colors.orange[900]
                                          : Colors.red[700],
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  letterSpacing: 0.5),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text("Phone: $phone",
                          style: GoogleFonts.poppins(
                              fontSize: 13, color: Colors.black54)),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Text("Code: ",
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black)),
                          Flexible(
                            child: SelectableText(
                              code,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange,
                                  fontSize: 15),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text("Expiry: $expiry",
                          style: GoogleFonts.poppins(
                              fontSize: 13, color: Colors.black54)),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (status == "active")
                      IconButton(
                        icon: const Icon(Icons.lock_person_rounded,
                            color: Colors.orange, size: 25),
                        tooltip: "Deactivate",
                        onPressed: () => _deactivateCode(id),
                      ),
                    if (status == "deactivated")
                      IconButton(
                        icon: const Icon(Icons.replay_rounded,
                            color: Colors.green, size: 25),
                        tooltip: "Activate Again",
                        onPressed: () => _activateCode(id),
                      ),
                    IconButton(
                      icon: const Icon(Icons.delete_forever,
                          color: Colors.redAccent, size: 23),
                      tooltip: "Delete",
                      onPressed: () => _deleteCode(id),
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

  Widget _buildEmptyState() => Padding(
        padding: const EdgeInsets.only(top: 40),
        child: Column(
          children: [
            Icon(Icons.history_toggle_off,
                size: 60, color: Colors.grey.withOpacity(0.5)),
            const SizedBox(height: 10),
            Text("No access codes generated yet.",
                style: GoogleFonts.poppins(
                    fontSize: 15,
                    color: Colors.grey[700],
                    fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _buildErrorCard(String error) => Card(
        color: Colors.red.shade50,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const Icon(Icons.error_outline, color: Colors.red),
              const SizedBox(height: 8),
              Text("Failed to load data",
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold, color: Colors.red)),
              const SizedBox(height: 8),
              Text(error,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(color: Colors.black87)),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                  onPressed: () => setState(() {}),
                  style:
                      ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                  icon: const Icon(Icons.refresh),
                  label: const Text("Retry")),
            ],
          ),
        ),
      );

  InputDecoration _inputDecoration(String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      );
}
