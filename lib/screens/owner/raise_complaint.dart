import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'complaint_history_page.dart';

class RaiseComplaintPage extends StatefulWidget {
  const RaiseComplaintPage({super.key});
  @override
  State<RaiseComplaintPage> createState() => _RaiseComplaintPageState();
}

class _RaiseComplaintPageState extends State<RaiseComplaintPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _hazardDescriptionController = TextEditingController();

  // Pre-selecting first hazard type
  String _hazardType = "Pothole";
  String _locationAddress = '';
  Position? _currentPosition;
  File? _pickedImage;
  XFile? _pickedXFile;
  final DateTime _chosenDateTime = DateTime.now();
  bool _isSubmitting = false;
  String? _uploadedImageUrl;
  late AnimationController _animController;

  final List<String> _hazardTypes = [
    "Pothole", "Debris", "Road Block", "Accident", "Tree Fallen",
    "Water-logging", "Speed Breaker", "Others"
  ];

  @override
  void initState() {
    super.initState();
    _animController =
        AnimationController(vsync: this, duration: const Duration(seconds: 8))
          ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animController.dispose();
    _hazardDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() => _locationAddress = "Fetching location...");
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => _locationAddress = "Location service disabled.");
        return;
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.denied &&
          permission != LocationPermission.deniedForever) {
        Position pos =
        await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
        setState(() => _currentPosition = pos);
        String address = await _getAddressFromLatLng(pos.latitude, pos.longitude);
        setState(() => _locationAddress = address);
      } else {
        setState(() => _locationAddress = "Permission denied.");
      }
    } catch (e) {
      setState(() => _locationAddress = "Error: ${e.toString()}");
    }
  }

  Future<String> _getAddressFromLatLng(double lat, double lng) async {
    final url = Uri.parse(
        "https://nominatim.openstreetmap.org/reverse?format=json&lat=$lat&lon=$lng");
    try {
      final response = await http.get(url, headers: {"User-Agent": "trinetra-app"});
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['display_name'] ?? "Unknown place";
      }
    } catch (e) {}
    return "Unknown place";
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? file =
        await picker.pickImage(source: ImageSource.camera, imageQuality: 78);
    if (file != null) {
      setState(() {
        _pickedXFile = file;
        _pickedImage = File(file.path);
      });
    }
  }

  Future<void> _pickMedia() async {
    final picker = ImagePicker();
    final XFile? file =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (file != null) {
      setState(() {
        _pickedXFile = file;
        _pickedImage = File(file.path);
      });
    }
  }

  Future<String?> _uploadToCloudinary() async {
    const cloudName = "db68ygk2m";
    const uploadPreset = "trinetra_uploads";
    final url =
        Uri.parse("https://api.cloudinary.com/v1_1/$cloudName/image/upload");
    var request = http.MultipartRequest('POST', url);
    request.fields['upload_preset'] = uploadPreset;
    if (_pickedImage != null) {
      request.files
          .add(await http.MultipartFile.fromPath('file', _pickedImage!.path));
    } else {
      return null;
    }
    var response = await request.send();
    if (response.statusCode == 200) {
      var data = await http.Response.fromStream(response);
      var result = jsonDecode(data.body);
      return result['secure_url'];
    } else {
      return null;
    }
  }

  Future<void> _submitComplaint() async {
    if (!_formKey.currentState!.validate()) return;
    if (_hazardType.isEmpty) {
      _showSnack('Select hazard type!', Colors.orange);
      return;
    }
    if (_currentPosition == null) {
      _showSnack('Fetch location first!', Colors.orange);
      return;
    }
    if (_pickedXFile == null) {
      _showSnack('Add photo of hazard!', Colors.orange);
      return;
    }
    setState(() => _isSubmitting = true);
    _uploadedImageUrl = await _uploadToCloudinary();
    if (_uploadedImageUrl == null) {
      setState(() => _isSubmitting = false);
      _showSnack('Image upload failed!', Colors.redAccent);
      return;
    }
    final user = FirebaseAuth.instance.currentUser;
    String? userName, userPhone;
    if (user != null) {
      try {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (userDoc.exists) {
          final data = userDoc.data()!;
          userName =
              data.containsKey('full_name') ? data['full_name'] : 'Unknown User';
          userPhone = data.containsKey('phone') ? data['phone'] : 'N/A';
        }
      } catch (e) {}
    }
    await FirebaseFirestore.instance.collection('complaints').add({
      'hazardType': _hazardType,
      'description': _hazardDescriptionController.text.trim(),
      'lat': _currentPosition!.latitude,
      'lng': _currentPosition!.longitude,
      'address': _locationAddress,
      'timestamp': DateTime.now(),
      'imageUrl': _uploadedImageUrl,
      'userId': user?.uid ?? 'guest',
      'userName': userName ?? 'Unknown User',
      'userPhone': userPhone ?? 'N/A',
      'status': 'Pending',
      'feedback': '',
    });
    setState(() => _isSubmitting = false);
    if (!mounted) return;
    _showSnack('Complaint raised successfully!', Colors.green);
    Future.delayed(const Duration(milliseconds: 800), () {
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => ComplaintHistoryPage(userId: user?.uid ?? '')));
    });
  }

  void _showSnack(String msg, Color color) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  void _goToHistory() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      _showSnack("Login required to view complaint history!", Colors.redAccent);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ComplaintHistoryPage(userId: user.uid),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color accentBtn = Color(0xFFF9A684);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text("Raise Complaint",
            style: GoogleFonts.poppins(
                color: Colors.deepOrange, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.deepOrange),
        actions: [
          IconButton(
            tooltip: "See Complaint History",
            icon: const Icon(Icons.history, color: Colors.deepOrange, size: 28),
            onPressed: _goToHistory,
          )
        ],
      ),
      backgroundColor: const Color(0xFFF6F7FF),
      body: AnimatedBuilder(
        animation: _animController,
        builder: (context, child) {
          return SafeArea(
              child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text("Fill the form below to report hazard",
                            style: GoogleFonts.poppins(
                                color: const Color(0xFF54377A),
                                fontWeight: FontWeight.w600,
                                fontSize: 17)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 19),
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Row(
                        children: [
                          Text("Add Hazard Image",
                              style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.camera_alt,
                                color: Colors.deepOrange, size: 30),
                            tooltip: "Take Photo",
                            onPressed: _pickImage,
                          ),
                          IconButton(
                            icon: const Icon(Icons.photo_library,
                                color: Colors.deepOrange, size: 30),
                            tooltip: "Gallery",
                            onPressed: _pickMedia,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_pickedImage != null)
                    Container(
                      margin: const EdgeInsets.symmetric(vertical: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(_pickedImage!,
                            height: 160,
                            width: double.infinity,
                            fit: BoxFit.cover),
                      ),
                    ),

                  const SizedBox(height: 15),
                  Text("Hazard Type",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                        border: Border.all(
                            color: Colors.deepOrange.shade100),
                        borderRadius: BorderRadius.circular(18),
                        color: Colors.white),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: DropdownButtonFormField<String>(
                      value: _hazardType,
                      isExpanded: true,
                      decoration: const InputDecoration.collapsed(hintText: ''),
                      icon: const Icon(Icons.arrow_drop_down_rounded,
                          color: Colors.deepOrange, size: 32),
                      style: GoogleFonts.poppins(
                          fontSize: 16, color: Colors.deepPurple),
                      items: _hazardTypes
                          .map((type) => DropdownMenuItem(
                        value: type,
                        child: Text(type,
                            style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w500)),
                      ))
                          .toList(),
                      onChanged: (v) => setState(() => _hazardType = v ?? _hazardTypes.first),
                      validator: (v) =>
                      (v == null || v.isEmpty)
                          ? 'Select hazard type'
                          : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text("Description (optional)",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _hazardDescriptionController,
                    maxLines: 2,
                    style: GoogleFonts.poppins(
                        color: Colors.black87, fontWeight: FontWeight.w400),
                    decoration: InputDecoration(
                      hintText: "Describe the hazard for fast action...",
                      hintStyle: GoogleFonts.poppins(color: Colors.black38),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(13)),
                      contentPadding:
                      const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                    ),
                  ),
                  const SizedBox(height: 19),
                  Text("Location",
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.location_on_rounded),
                          label: const Text("Fetch Current Location"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.deepPurple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(13)),
                          ),
                          onPressed: _fetchCurrentLocation,
                        ),
                      ),
                      const SizedBox(width: 14),
                      if (_locationAddress.isNotEmpty)
                        Icon(Icons.check_circle, color: Colors.green, size: 25)
                    ],
                  ),
                  if (_currentPosition != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 14, left: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(Icons.gps_fixed,
                                color: Colors.deepPurple, size: 17),
                            Text(
                                " Co-ordinates: ${_currentPosition!.latitude.toStringAsFixed(6)}, ${_currentPosition!.longitude.toStringAsFixed(6)}",
                                style: GoogleFonts.poppins(
                                    color: Colors.deepPurple,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 14)),
                          ]),
                          Text("Place: $_locationAddress",
                              style: GoogleFonts.poppins(
                                  color: Colors.black,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  const SizedBox(height: 17),
                  Row(
                    children: [
                      Expanded(
                          child: _buildFieldInfo("Date",
                              DateFormat('yMMMd').format(_chosenDateTime))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: _buildFieldInfo("Time",
                              DateFormat('h:mm a').format(_chosenDateTime))),
                    ],
                  ),
                  const SizedBox(height: 23),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitComplaint,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accentBtn,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999)),
                        elevation: 6,
                      ),
                      child: _isSubmitting
                          ? const CircularProgressIndicator(color: Colors.white)
                          : Text("RAISE COMPLAINT",
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.history_rounded,
                          color: Colors.deepOrange),
                      label: Text("See Complaint History",
                          style: GoogleFonts.poppins(
                              color: Colors.deepOrange,
                              fontSize: 20,
                              fontWeight: FontWeight.w800)),
                      onPressed: _goToHistory,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            vertical: 13, horizontal: 24),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ));
        },
      ),
    );
  }

  Widget _buildFieldInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.black54,
                fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: Colors.white,
            border: Border.all(color: Colors.black12),
          ),
          child: Text(value,
              style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: Colors.black87)),
        ),
      ],
    );
  }
}