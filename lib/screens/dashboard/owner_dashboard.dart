import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:trinetra/screens/profile/owner_profile_page.dart';
import 'package:trinetra/screens/dashboard/owner_analytics_page.dart';
import 'package:trinetra/screens/owner/raise_complaint.dart';
import 'package:trinetra/screens/owner/temp_code.dart';

class OwnerDashboard extends StatefulWidget {
  const OwnerDashboard({super.key});

  @override
  State<OwnerDashboard> createState() => _OwnerDashboardState();
}

class _OwnerDashboardState extends State<OwnerDashboard> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  int _currentIndex = 0;
  bool _journeyMode = false;

  Position? _currentPosition;
  StreamSubscription<Position>? _positionStream;
  bool _locationGranted = false;

  @override
  void initState() {
    super.initState();
    _checkAndFetchLocation();
    _startLocationUpdates();
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    super.dispose();
  }

  Future<void> _checkAndFetchLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        _showLocationServiceDialog();
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever) {
      final position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() {
        _currentPosition = position;
        _locationGranted = true;
      });
    } else {
      setState(() => _locationGranted = false);
      if (mounted) {
        _showPermissionDeniedSnack();
      }
    }
  }

  void _startLocationUpdates() {
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((Position position) {
      setState(() {
        _currentPosition = position;
      });
    });
  }

  void _showLocationServiceDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Location Service Disabled"),
        content: const Text(
            "Please enable location services to use live tracking features."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  void _showPermissionDeniedSnack() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Location permission denied or restricted.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  void _showJourneyModeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text("Journey Mode Activated",
            style: TextStyle(
                color: Color(0xFF54377A),
                fontWeight: FontWeight.bold,
                fontSize: 20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_car, color: Color(0xFFCA445B), size: 40),
            const SizedBox(height: 12),
            Text(
              "You’re now visible to hazard alerts & journey analytics.",
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(fontSize: 15),
            ),
          ],
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xFFCA445B),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Got it!"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildLivePage(),
      const OwnerAnalyticsPage(),
      OwnerProfilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF9F7FB),
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFFCA445B),
        unselectedItemColor: Colors.black38,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined), label: 'Live'),
          BottomNavigationBarItem(
              icon: Icon(Icons.analytics_outlined), label: 'Analytics'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  // --------- LIVE PAGE STYLING AND FUNCTIONALITY -------------
  Widget _buildLivePage() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return const Center(child: Text("User not logged in"));

    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
              child: CircularProgressIndicator(color: Colors.deepOrange));
        }
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(
            child: Text("User data not found",
                style: TextStyle(color: Colors.black54)),
          );
        }
        final data = snapshot.data!.data() as Map<String, dynamic>;
        final fullName = data['full_name'] ?? 'Owner';
        final firstName = fullName.toString().split(' ').first;
        final vehicle = data['vehicle_registration'] ?? 'N/A';

        return Container(
          color: const Color(0xFFF9F7FB),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 60,
                        height: 60,
                        color: const Color(0xFFEEDFFD),
                        child: const Icon(Icons.person_rounded,
                            size: 37, color: Color(0xFFB07ED6)),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
        // 🚩 UPDATED: First name only, ellipsized, max 180px wide
        SizedBox(
          width: 180,
          child: Text(
            "Hi, $firstName 👋",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
                fontSize: 22,
                color: Colors.black87,
                fontWeight: FontWeight.w800),
          ),
        ),
        Text("Vehicle: $vehicle",
            style: GoogleFonts.poppins(
                fontSize: 15, color: Colors.black54)),
      ],
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Journey Mode Toggle
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF6F7FF),
                    borderRadius: BorderRadius.circular(100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 19,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                  child: Row(
                    children: [
                      Icon(
                        _journeyMode
                            ? Icons.drive_eta_rounded
                            : Icons.local_parking,
                        color: _journeyMode
                            ? const Color(0xFFCA445B)
                            : Colors.black38,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          _journeyMode
                              ? "Journey Mode: ON"
                              : "Journey Mode: OFF",
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                              fontSize: 16),
                        ),
                      ),
                      Switch(
                        value: _journeyMode,
                        onChanged: (val) {
                          setState(() => _journeyMode = val);
                          if (val) _showJourneyModeDialog();
                        },
                        activeColor: const Color(0xFFCA445B),
                        inactiveThumbColor: const Color(0xFFD6D6D6),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ✅ Updated Map Section (enhanced style)
                Center(
                  child: Container(
                    width: MediaQuery.of(context).size.width * 0.92,
                    height: MediaQuery.of(context).size.height * 0.48,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: const Color(0xFFB07ED6).withOpacity(0.6),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFCA445B).withOpacity(0.10),
                          blurRadius: 25,
                          spreadRadius: 2,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: _locationGranted && _currentPosition != null
                          ? FlutterMap(
                              options: MapOptions(
                                center: LatLng(
                                  _currentPosition!.latitude,
                                  _currentPosition!.longitude,
                                ),
                                zoom: 16.5,
                                interactionOptions:
                                    const InteractionOptions(
                                  flags: InteractiveFlag.pinchZoom |
                                      InteractiveFlag.drag |
                                      InteractiveFlag.doubleTapZoom,
                                ),
                              ),
                              children: [
                                TileLayer(
                                  urlTemplate:
                                      'https://{s}.tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
                                  subdomains: const ['a', 'b', 'c'],
                                  userAgentPackageName: 'com.example.trinetra',
                                ),
                                MarkerLayer(
                                  markers: [
                                    Marker(
                                      width: 70,
                                      height: 70,
                                      point: LatLng(
                                        _currentPosition!.latitude,
                                        _currentPosition!.longitude,
                                      ),
                                      child: Stack(
                                        alignment: Alignment.center,
                                        children: [
                                          Container(
                                            width: 60,
                                            height: 60,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: const Color(0xFFCA445B)
                                                  .withOpacity(0.25),
                                            ),
                                          ),
                                          Image.asset(
                                            'assets/images/car_live2.png',
                                            width: 44,
                                            height: 44,
                                            fit: BoxFit.contain,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            )
                          : const Center(
                              child: Text(
                                "Location not available.\nGrant GPS access for live tracking.",
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.redAccent,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 15),

                // GPS refresh button
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    FloatingActionButton(
                      backgroundColor: const Color(0xFFCA445B),
                      mini: true,
                      onPressed: _checkAndFetchLocation,
                      child: const Icon(Icons.my_location,
                          size: 22, color: Colors.white),
                    ),
                  ],
                ),

                const SizedBox(height: 22),

                // Alerts and buttons remain unchanged ...
                StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('live_alerts')
                      .orderBy('created_at', descending: true)
                      .limit(6)
                      .snapshots(),
                  builder: (context, snapshot) {
                    final docs = snapshot.data?.docs ?? [];
                    return Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9F2D9),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                            color: const Color(0xFFB07ED6), width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.06),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 17, horizontal: 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.warning_amber_rounded,
                                    color: const Color(0xFFCA445B), size: 26),
                                const SizedBox(width: 12),
                                Text(
                                  "Live Alerts",
                                  style: GoogleFonts.poppins(
                                    color: Colors.deepOrange,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            docs.isNotEmpty
                                ? ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: docs.length,
                                    separatorBuilder: (c, i) =>
                                        const SizedBox(height: 4),
                                    itemBuilder: (c, i) {
                                      final alert = docs[i].data()
                                          as Map<String, dynamic>;
                                      return Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                left: 2,
                                                right: 7,
                                                top: 1,
                                                bottom: 1),
                                            child: Icon(Icons.circle,
                                                color: const Color(
                                                    0xFFCA445B),
                                                size: 8),
                                          ),
                                          Flexible(
                                            child: Text(
                                              alert['message'] ??
                                                  "Hazard Alert",
                                              style: GoogleFonts.poppins(
                                                  color: Colors.black87,
                                                  fontWeight:
                                                      FontWeight.w500,
                                                  fontSize: 13),
                                            ),
                                          ),
                                          if (alert['type'] == "critical")
                                            Container(
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 6,
                                                      vertical: 2),
                                              decoration: BoxDecoration(
                                                  color: Colors.redAccent,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          8)),
                                              child: Text(
                                                "URGENT",
                                                style: GoogleFonts.poppins(
                                                    color: Colors.white,
                                                    fontSize: 11,
                                                    fontWeight:
                                                        FontWeight.w700),
                                              ),
                                            ),
                                        ],
                                      );
                                    },
                                  )
                                : Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      "No active alerts. All clear!",
                                      style: GoogleFonts.poppins(
                                          color: Colors.green,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 13),
                                    ),
                                  ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 24),

                // Action Buttons remain unchanged
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF54377A),
                          padding: const EdgeInsets.symmetric(vertical: 15 , horizontal: 12),
                          elevation: 8,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
                        icon: const Icon(Icons.warning_amber_rounded,
                            color: Colors.white),
                        label: Text(
                          "Raise Road Complaint",
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700),
                        ),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => RaiseComplaintPage()));
                        },
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFCA445B),
                          padding: const EdgeInsets.symmetric(vertical: 15,
                              horizontal: 10),
                          elevation: 8,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
                        icon: const Icon(Icons.admin_panel_settings_outlined,
                            color: Colors.white),
                        label: Text(
                          "Driver/Temp-Access",
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700),
                        ),
                        onPressed: () {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const TempCodeScreen()));
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }
}
