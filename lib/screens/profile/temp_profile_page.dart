import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class TempProfilePage extends StatelessWidget {
  final String phone;
  final String code;

  const TempProfilePage({super.key, required this.phone, required this.code});

  String _expiryFancy(Timestamp expiryTs) {
    final expiry = expiryTs.toDate().toLocal();
    final now = DateTime.now();
    final diff = expiry.difference(now);
    if (diff.isNegative) return "Access expired";
    if (diff < const Duration(days: 1)) return "Expiring today (${_dateStr(expiry)})";
    final days = (diff.inSeconds + 86399) ~/ 86400;
    return days == 1
      ? "1 day left (${_dateStr(expiry)})"
      : "$days days left (${_dateStr(expiry)})";
  }
  String _dateStr(DateTime dt) => "${dt.day.toString().padLeft(2, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.year}";

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Color(0xFFCA445B)),
        titleSpacing: 0,
        title: Row(
          children: [
            const SizedBox(width: 8),
            const Icon(Icons.person_outline, color: Color(0xFFCA445B), size: 24),
            const SizedBox(width: 4),
            Text("Profile",
                style: GoogleFonts.poppins(
                  color: const Color(0xFFCA445B),
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                )),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: firestore
            .collection('temp_access_codes')
            .where('code', isEqualTo: code)
            .limit(1)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: Color(0xFFCA445B)));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
                child: Text("No user data found",
                    style: TextStyle(color: Colors.black54, fontSize: 16)));
          }
          final data = snapshot.data!.docs.first.data() as Map<String, dynamic>;
          final name = data['driver_name']?.toString() ?? 'User';
          final phoneDisp = data['phone']?.toString() ?? phone;
          final codeUsed = data['code']?.toString() ?? code;
          final expiryTs = data['expiry_at'] as Timestamp?;
          final createdAt = data['created_at'] as Timestamp?;
          final status = (data['status'] ?? "active").toString();

          return Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 32),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFCA445B).withOpacity(0.13),
                          blurRadius: 45,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: CircleAvatar(
                      radius: 54,
                      backgroundColor: const Color(0xFFEEDFFD),
                      child: const Icon(Icons.person_rounded,
                          color: Color(0xFFB07ED6), size: 61),
                    ),
                  ),
                  Text(name,
                      style: GoogleFonts.poppins(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          letterSpacing: 0.3)),
                  const SizedBox(height: 4),
                  Text("Temporary Access User",
                      style: GoogleFonts.poppins(
                        color: Colors.grey.shade600,
                        fontSize: 15,
                        letterSpacing: 0.05,
                      )),
                  if (status.toLowerCase() == "deactivated" || status.toLowerCase() == "expired")
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Chip(
                        backgroundColor: Colors.red[100],
                        avatar: const Icon(Icons.report, size: 17, color: Colors.redAccent),
                        label: Text(
                          status.toUpperCase(),
                          style: GoogleFonts.poppins(
                            color: Colors.redAccent, fontWeight: FontWeight.bold),
                        ),
                      ),
                    )
                  else if (status.toLowerCase() != "active")
                    Padding(
                      padding: const EdgeInsets.only(top: 9),
                      child: Chip(
                        backgroundColor: Colors.blue[50],
                        label: Text(
                          status.toUpperCase(),
                          style: GoogleFonts.poppins(
                            color: Colors.blue[900], fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  const SizedBox(height: 26),

                  _infoCard(Icons.phone_android, "Phone Number", phoneDisp),
                  const SizedBox(height: 15),
                  _infoCard(Icons.vpn_key_rounded, "Access Code", codeUsed),
                  const SizedBox(height: 15),
                  if (createdAt != null)
                    _infoCard(Icons.date_range, "Access Created",
                      _dateStr(createdAt.toDate().toLocal())
                    ),
                  const SizedBox(height: 15),
                  if (expiryTs != null)
                    _infoCard(Icons.hourglass_bottom_rounded, "Expiry",
                        _expiryFancy(expiryTs)),
                  const SizedBox(height: 15),
                  _infoCard(Icons.verified_rounded, "Status", status.capitalize()),
                  const SizedBox(height: 33),

                  Material(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.white,
                    elevation: 2.5,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 19.0, horizontal: 15),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.info_outline, color: Colors.deepOrange.shade300, size: 22),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              "For any issues or urgent deactivation, contact the sector admin or your organization head.",
                              style: GoogleFonts.poppins(
                                fontSize: 13.2, color: Colors.black87, height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 35),

                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.logout_rounded, color: Colors.white),
                    label: Text("Logout",
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFCA445B),
                      minimumSize: const Size(double.infinity, 50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                  ),
                  const SizedBox(height: 15),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _infoCard(IconData icon, String label, String value) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.051),
              blurRadius: 12,
              spreadRadius: 2.5,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: const Color(0xFFB07ED6).withOpacity(0.13),
            radius: 22,
            child: Icon(icon, color: const Color(0xFFCA445B), size: 24),
          ),
          const SizedBox(width: 17),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: GoogleFonts.poppins(
                        color: Colors.grey.shade600,
                        fontSize: 13.2,
                        letterSpacing: 0.04)),
                const SizedBox(height: 4),
                Text(value,
                    style: GoogleFonts.poppins(
                        color: label == "Status"
                            ? (value.toLowerCase() == "active"
                                ? Colors.green[800]
                                : Colors.redAccent)
                            : Colors.black87,
                        fontWeight: FontWeight.w600,
                        fontSize: 15.2,
                        letterSpacing: 0.14)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension StringCasing on String {
  String capitalize() {
    if (isEmpty) return this;
    return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
  }
}