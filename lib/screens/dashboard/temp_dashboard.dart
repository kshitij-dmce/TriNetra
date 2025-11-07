import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:trinetra/screens/profile/temp_profile_page.dart';

class TempDashboard extends StatefulWidget {
  final String phone; // raw phone string passed from login (may include +91 etc.)
  final String code;  // temp access code

  const TempDashboard({
    super.key,
    required this.phone,
    required this.code,
  });

  @override
  State<TempDashboard> createState() => _TempDashboardState();
}

class _TempDashboardState extends State<TempDashboard> with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Navigation
  int _currentIndex = 0;

  // Journey Mode
  bool _journeyMode = false;

  // Location
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStream;
  bool _locationGranted = false;

  // Temp access record
  bool _loadingRecord = true;
  String? _recordError;
  DocumentSnapshot<Map<String, dynamic>>? _recordDoc;

  // Map
  final MapController _mapController = MapController();
  late final AnimationController _pulseController;

 @override
void initState() {
  super.initState();
  _pulseController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();
  _fetchAccessRecordOnce();
  _initLocation();
}

  @override
  void dispose() {
    _positionStream?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  // -------------------- Static Alerts --------------------

  List<Map<String, String>> get _staticAlerts => const [
        {
          'message': 'Potholes 10 m ahead — slow down',
          'type': 'warning',
        },
        {
          'message': 'Accident reported 1.2 km ahead — expect delays',
          'type': 'critical',
        },
        {
          'message': 'Road work for next 500 m — keep left',
          'type': 'info',
        },
      ];

  // -------------------- Access Record Logic --------------------

  String _normalizePhone(String input) => input.replaceAll(RegExp(r'[^0-9]'), '');

  bool _phoneMatches(dynamic valueFromDoc) {
    if (valueFromDoc == null) return true;
    final target = _normalizePhone(widget.phone);
    if (valueFromDoc is int) return valueFromDoc.toString() == target;
    if (valueFromDoc is String) return _normalizePhone(valueFromDoc) == target;
    return false;
  }

  Future<void> _fetchAccessRecordOnce() async {
    setState(() {
      _loadingRecord = true;
      _recordError = null;
    });

    try {
      final qs = await _firestore
          .collection('temp_access_codes')
          .where('code', isEqualTo: widget.code)
          .limit(1)
          .get();

      if (qs.docs.isEmpty) {
        setState(() {
          _recordError = 'No access record found for this code.';
          _loadingRecord = false;
        });
        return;
      }

      final doc = qs.docs.first;
      final data = doc.data();
      if (!_phoneMatches(data['phone'])) {
        debugPrint('Phone mismatch (non-blocking). Provided: ${widget.phone} Stored: ${data['phone']}');
      }

      final status = (data['status'] ?? 'active').toString().toLowerCase();
      final expiryTs = data['expiry_at'];
      final expiryLocal = expiryTs is Timestamp ? expiryTs.toDate().toLocal() : null;
      final now = DateTime.now();

      if (expiryLocal != null && expiryLocal.isBefore(now)) {
        setState(() {
          _recordError = 'This access code is expired.';
          _loadingRecord = false;
        });
        return;
      }
      if (status == 'deactivated') {
        setState(() {
          _recordError = 'This access code is deactivated.';
          _loadingRecord = false;
        });
        return;
      }

      setState(() {
        _recordDoc = doc;
        _loadingRecord = false;
      });
    } catch (e, st) {
      debugPrint('Access record fetch error: $e\n$st');
      setState(() {
        _recordError = 'Failed to load access record.';
        _loadingRecord = false;
      });
    }
  }

  String _expiryLabel(Timestamp? expiryTs) {
    if (expiryTs == null) return 'Access active';
    final expiryLocal = expiryTs.toDate().toLocal();
    final now = DateTime.now();
    final diff = expiryLocal.difference(now);

    if (diff.isNegative) return 'Access expired';
    if (diff < const Duration(days: 1)) return 'Expiring today';

    final seconds = diff.inSeconds;
    final daysInclusive = (seconds + 86400 - 1) ~/ 86400; // ceil
    return daysInclusive == 1
        ? 'Access valid for 1 day'
        : 'Access valid for $daysInclusive days';
  }

  // -------------------- Location Logic --------------------

  Future<void> _initLocation() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) _showLocationServiceDialog();
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission != LocationPermission.denied &&
        permission != LocationPermission.deniedForever) {
      try {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
        );
        if (!mounted) return;
        setState(() {
          _currentPosition = pos;
          _locationGranted = true;
        });

        _positionStream = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 5,
          ),
        ).listen((p) {
          if (!mounted) return;
          setState(() => _currentPosition = p);
        });
      } catch (e) {
        debugPrint('Location init error: $e');
        if (!mounted) return;
        setState(() => _locationGranted = false);
      }
    } else {
      if (!mounted) return;
      setState(() => _locationGranted = false);
      _showPermissionDeniedSnack();
    }
  }

  void _showLocationServiceDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Location Service Disabled'),
        content: const Text('Enable location services to use live tracking features.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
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

  // -------------------- Journey Mode Dialog --------------------

  void _showJourneyModeDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Journey Mode Activated',
          style: TextStyle(
            color: Color(0xFF54377A),
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.directions_car, color: Color(0xFFCA445B), size: 40),
            const SizedBox(height: 12),
            Text(
              'You are now visible to road update intelligence & static safety alerts.',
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
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it!'),
          ),
        ],
      ),
    );
  }

  // -------------------- Build --------------------

  @override
  Widget build(BuildContext context) {
    final pages = [
  _buildDashboard(),
  TempProfilePage(phone: widget.phone, code: widget.code),
];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FB),
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFFCA445B),
        unselectedItemColor: Colors.black38,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_customize_rounded),
            label: 'Dashboard',
          ),
            BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard() {
    if (_loadingRecord) {
      return const Center(child: CircularProgressIndicator(color: Colors.deepOrange));
    }

    if (_recordError != null || _recordDoc == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            _recordError ?? 'No access record found.',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54, fontSize: 16),
          ),
        ),
      );
    }

    final data = _recordDoc!.data()!;
    final name = (data['driver_name'] ?? 'Temporary User').toString();
    final code = (data['code'] ?? widget.code).toString();
    final expiryTs = data['expiry_at'] as Timestamp?;
    final remainingLabel = _expiryLabel(expiryTs);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(name: name, code: code, remainingLabel: remainingLabel),
          const SizedBox(height: 22),
          _journeyModeToggle(),
          const SizedBox(height: 26),
          _mapCard(),
          const SizedBox(height: 26),
          _staticAlertsCard(),
          const SizedBox(height: 5),
        ],
      ),
    );
  }

  // -------------------- Header --------------------

  Widget _header({required String name, required String code, required String remainingLabel}) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            width: 64,
            height: 64,
            color: const Color(0xFFEEDFFD),
            child: const Icon(Icons.person_rounded, size: 40, color: Color(0xFFB07ED6)),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hi, $name 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  color: Colors.black87,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                remainingLabel,
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  color: remainingLabel == 'Expiring today'
                      ? Colors.deepOrange
                      : remainingLabel == 'Access expired'
                          ? Colors.redAccent
                          : Colors.black54,
                  fontWeight: remainingLabel == 'Expiring today'
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Code: $code',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // -------------------- Journey Mode Toggle --------------------

  Widget _journeyModeToggle() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF6F7FF),
        borderRadius: BorderRadius.circular(100),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
      child: Row(
        children: [
          Icon(
            _journeyMode ? Icons.drive_eta_rounded : Icons.local_parking,
            color: _journeyMode ? const Color(0xFFCA445B) : Colors.black38,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              _journeyMode ? 'Journey Mode: ON' : 'Journey Mode: OFF',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                fontSize: 16,
              ),
            ),
          ),
          Switch(
            value: _journeyMode,
            onChanged: (val) {
              setState(() => _journeyMode = val);
              if (val) {
                _showJourneyModeDialog();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text('Journey Mode OFF'),
                    backgroundColor: Colors.grey[700],
                  ),
                );
              }
            },
            activeColor: const Color(0xFFCA445B),
            inactiveThumbColor: const Color(0xFFD6D6D6),
          ),
        ],
      ),
    );
  }

  // -------------------- Map Card --------------------

  Widget _mapCard() {
    return Center(
      child: Container(
        width: MediaQuery.of(context).size.width * 0.97,
        height: MediaQuery.of(context).size.height * 0.45,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: const Color(0xFFB07ED6).withOpacity(0.55), width: 2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFCA445B).withOpacity(0.10),
              blurRadius: 30,
              spreadRadius: 2,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
            child: Stack(
            children: [
              if (_locationGranted && _currentPosition != null)
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    center: LatLng(
                      _currentPosition!.latitude,
                      _currentPosition!.longitude,
                    ),
                    zoom: 15.5,
                    maxZoom: 18,
                    minZoom: 3,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.pinchZoom |
                          InteractiveFlag.drag |
                          InteractiveFlag.doubleTapZoom |
                          InteractiveFlag.flingAnimation,
                    ),
                  ),
                  children: [
                   TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      subdomains: ['a', 'b', 'c'],
                      retinaMode: true,
                    ),
                    if (_currentPosition?.accuracy != null)
                      CircleLayer(
                        circles: [
                          CircleMarker(
                            point: LatLng(
                              _currentPosition!.latitude,
                              _currentPosition!.longitude,
                            ),
                            useRadiusInMeter: true,
                            radius: (_currentPosition!.accuracy).clamp(15, 80).toDouble(),
                            color: const Color(0xFFCA445B).withOpacity(0.08),
                            borderStrokeWidth: 1,
                            borderColor: const Color(0xFFCA445B).withOpacity(0.22),
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          width: 92,
                          height: 92,
                          point: LatLng(
                            _currentPosition!.latitude,
                            _currentPosition!.longitude,
                          ),
                          child: AnimatedBuilder(
                            animation: _pulseController,
                            builder: (context, child) {
                              final t = _pulseController.value;
                              final size = 44 + (t * 30);
                              final opacity = (1 - t) * 0.35;
                              return Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0xFFCA445B).withOpacity(opacity),
                                    ),
                                  ),
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFFCA445B),
                                    ),
                                    child: Center(
                                      child: Image.asset(
                                        'assets/images/car_live2.png',
                                        width: 28,
                                        height: 28,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                    const RichAttributionWidget(
                      attributions: [
                        TextSourceAttribution(
                          '© OpenStreetMap contributors',
                          onTap: null,
                        ),
                      ],
                    ),
                  ],
                )
              else
                const Center(
                  child: Text(
                    'Location not available.\nGrant GPS access for live tracking.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              Positioned(
                right: 14,
                top: 14,
                child: Column(
                  children: [
                    _MapButton(
                      icon: Icons.add,
                      onTap: () {
                        final z = _mapController.camera.zoom;
                        _mapController.move(_mapCenter(), (z + 0.6).clamp(3, 18));
                      },
                    ),
                    const SizedBox(height: 10),
                    _MapButton(
                      icon: Icons.remove,
                      onTap: () {
                        final z = _mapController.camera.zoom;
                        _mapController.move(_mapCenter(), (z - 0.6).clamp(3, 18));
                      },
                    ),
                    const SizedBox(height: 10),
                    _MapButton(
                      icon: Icons.my_location,
                      onTap: () {
                        if (_currentPosition != null) {
                          _mapController.move(
                            LatLng(
                              _currentPosition!.latitude,
                              _currentPosition!.longitude,
                            ),
                            16,
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  LatLng _mapCenter() {
    if (_currentPosition != null) {
      return LatLng(_currentPosition!.latitude, _currentPosition!.longitude);
    }
    return const LatLng(28.7041, 77.1025); // Fallback (Delhi coordinates)
  }

  // -------------------- Static Alerts Card --------------------

  Widget _staticAlertsCard() {
    final items = _staticAlerts;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFFF9F2D9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFB07ED6), width: 1.6),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFCA445B), size: 28),
                const SizedBox(width: 12),
                Text(
                  'Road Alerts',
                  style: GoogleFonts.poppins(
                    color: Colors.deepOrange,
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                  ),
                ),
                const Spacer(),
                Text(
                  '${items.length}',
                  style: GoogleFonts.poppins(
                    color: Colors.black54,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final alert = items[i];
                final type = (alert['type'] ?? '').toLowerCase();
                final color = switch (type) {
                  'critical' => Colors.redAccent,
                  'warning' => Colors.deepOrange,
                  'info' => Colors.blueGrey,
                  _ => Colors.orange,
                };
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: color.withOpacity(0.35)),
                    boxShadow: [
                      BoxShadow(
                        color: color.withOpacity(0.08),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    leading: CircleAvatar(
                      radius: 22,
                      backgroundColor: color.withOpacity(0.12),
                      child: Icon(
                        type == 'critical'
                            ? Icons.report_gmailerrorred_rounded
                            : type == 'warning'
                                ? Icons.warning_amber_rounded
                                : Icons.info_outline,
                        color: color,
                      ),
                    ),
                    title: Text(
                      alert['message'] ?? 'Hazard Alert',
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 14.5,
                        color: Colors.black87,
                      ),
                    ),
                    trailing: type == 'critical'
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'URGENT',
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          )
                        : null,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------- Map Button --------------------

class _MapButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _MapButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withOpacity(0.95),
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: Colors.black26,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: const Color(0xFFCA445B)),
        ),
      ),
    );
  }
}