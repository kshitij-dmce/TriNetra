import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class OwnerAnalyticsPage extends StatelessWidget {
  const OwnerAnalyticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Fresh background (pastel)
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF9F8FF), Color(0xFFEABFFF)],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text("Analytics & Reports",
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold,
                    fontSize: 23,
                    color: Colors.deepOrange)),
            const SizedBox(height: 16),
            // Main stats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _circleStat("🚗", "KM Driven", "274"),
                _circleStat("🕳️", "Potholes\nDetected", "15"),
                _circleStat("⚠️", "Alerts", "6"),
              ],
            ),
            const SizedBox(height: 28),
            // Graph (mocked bar graph)
            Text("Trips This Week",
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Colors.black87)),
            const SizedBox(height: 12),
            // SOLUTION: Constrain the height and wrap in IntrinsicHeight, use SafeArea and ClipRRect to avoid overflows
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 140,
                maxHeight: 180, // prevent exceeding and allow bars to not overflow
              ),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 4), // give breathing space
                child: _mockGraph(),
              ),
            ),
            const SizedBox(height: 32),
            // More stats/guide
            Text("Latest Insights",
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: Colors.black87)),
            const SizedBox(height: 10),
            _insightTile("Road condition in your city is mostly good."),
            _insightTile("Average hazard resolution time: 8min."),
            _insightTile("Pothole reporting streak: 4 days!"),
            const SizedBox(height: 38),
          ],
        ),
      ),
    );
  }

  Widget _circleStat(String emoji, String label, String value) {
    return Expanded(
      child: Column(
        children: [
          Container(
            width: 66,
            height: 66,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.deepOrange.withOpacity(0.12),
            ),
            child: Center(
              child: Text(emoji, style: const TextStyle(fontSize: 30)),
            ),
          ),
          const SizedBox(height: 7),
          Text(value,
              style: GoogleFonts.poppins(
                  color: Colors.deepOrange,
                  fontWeight: FontWeight.w700,
                  fontSize: 19)),
          const SizedBox(height: 3),
          Text(label,
              textAlign: TextAlign.center,
              style:
                  GoogleFonts.poppins(fontSize: 12, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _mockGraph() {
    // Bar graph mock
    final data = [5, 8, 11, 9, 13, 7, 14];
    final maxVal = data.reduce((a, b) => a > b ? a : b);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: List.generate(data.length, (idx) {
            final v = data[idx];
            final barHeight = (v / maxVal) * 70 + 14; // make sure nothing exceeds graph height
            final day = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][idx];
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    height: barHeight,
                    width: 16,
                    decoration: BoxDecoration(
                      color: Colors.orangeAccent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(day,
                      style: GoogleFonts.poppins(
                          color: Colors.black54, fontSize: 11)),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _insightTile(String msg) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        boxShadow: [
          BoxShadow(
              color: Colors.deepOrange.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline,
              color: Colors.deepOrange[300], size: 22),
          const SizedBox(width: 9),
          Expanded(
              child: Text(msg,
                  style: GoogleFonts.poppins(
                      color: Colors.black87, fontSize: 13))),
        ],
      ),
    );
  }
}