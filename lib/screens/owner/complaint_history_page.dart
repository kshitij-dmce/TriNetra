import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

class ComplaintHistoryPage extends StatefulWidget {
  final String userId;

  const ComplaintHistoryPage({super.key, required this.userId});

  @override
  State<ComplaintHistoryPage> createState() => _ComplaintHistoryPageState();
}

class _ComplaintHistoryPageState extends State<ComplaintHistoryPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Complaint History",
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFFCA445B),
      ),
      backgroundColor: const Color(0xFFF7F6FB),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('complaints')
            .where('userId', isEqualTo: widget.userId)
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Error loading complaints!"));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Text("No complaints found."));
          }

          final complaints = snapshot.data!.docs;

          return ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: complaints.length,
            itemBuilder: (context, idx) {
              final data = complaints[idx].data() as Map<String, dynamic>;
              final status = (data['status'] ?? '').toString();
              final hazardType = (data['hazardType'] ?? '').toString();
              final description = (data['description'] ?? '').toString();
              final imageUrl = (data['imageUrl'] ?? '').toString();
              final feedback = (data['feedback'] ?? '').toString();
              final timestamp = (data['timestamp'] as Timestamp?)?.toDate();
              final address = (data['address'] ?? '') as String;

              Color statusColor = Colors.orange;
              String statusLabel = status;
              if (status.toLowerCase() == 'resolved') {
                statusColor = Colors.green;
                statusLabel = "Resolved";
              } else if (status.toLowerCase() == 'pending') {
                statusColor = Colors.amber;
                statusLabel = "Pending";
              } else if (status.toLowerCase() == 'unresolved') {
                statusColor = Colors.redAccent;
                statusLabel = "Unresolved";
              }

              return Card(
                elevation: 5,
                margin: const EdgeInsets.only(bottom: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (imageUrl.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            imageUrl,
                            height: 180,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (c, o, s) => Container(
                                height: 180,
                                color: Colors.grey[300],
                                child: Center(
                                    child: Icon(Icons.broken_image, size: 44))),
                          ),
                        ),
                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9F2D9),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: const Color(0xFFB07ED6), width: 1),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.warning_amber_rounded,
                                  color: Color(0xFFCA445B),
                                  size: 22,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  hazardType,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.13),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  status.toLowerCase() == 'resolved'
                                      ? Icons.check_circle_outline
                                      : status.toLowerCase() == 'pending'
                                          ? Icons.hourglass_top
                                          : Icons.cancel_outlined,
                                  color: statusColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  statusLabel,
                                  style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      color: statusColor,
                                      fontSize: 15),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (timestamp != null)
                        Text(
                          "Created: ${timestamp.day}/${timestamp.month}/${timestamp.year}  ${timestamp.hour.toString().padLeft(2, '0')}:${timestamp.minute.toString().padLeft(2, '0')}",
                          style: GoogleFonts.poppins(
                              fontSize: 13,
                              color: Colors.black45,
                              fontWeight: FontWeight.w500),
                        ),
                      const SizedBox(height: 10),

                      Text(
                        description,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          fontSize: 15.2,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Location Name/Address (not co-ordinates now)
                      if (address.isNotEmpty)
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined,
                                color: Colors.deepPurple, size: 18),
                            Expanded(
                              child: Text(
                                address,
                                style: GoogleFonts.poppins(
                                  color: Colors.deepPurple,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 18),

                      if (status.toLowerCase() == 'resolved')
                        (feedback.isEmpty)
                            ? ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(10))),
                                onPressed: () async {
                                  final result = await showDialog<String>(
                                      context: context,
                                      builder: (ctx) => _ProgressDialog());
                                  if (result != null && result.isNotEmpty) {
                                    await snapshot.data!.docs[idx]
                                        .reference
                                        .update({'feedback': result});
                                    setState(() {});
                                  }
                                },
                                child: Text(
                                  "Mark Progress",
                                  style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white),
                                ),
                              )
                            : Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                    color: Colors.green[50],
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: Colors.green, width: 1)),
                                child: Row(
                                  children: [
                                    const Icon(Icons.thumb_up,
                                        color: Colors.green),
                                    const SizedBox(width: 6),
                                    Text(
                                      "Progress: $feedback",
                                      style: GoogleFonts.poppins(
                                          color: Colors.green[900],
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              )
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _ProgressDialog extends StatefulWidget {
  @override
  State<_ProgressDialog> createState() => _ProgressDialogState();
}

class _ProgressDialogState extends State<_ProgressDialog> {
  String selected = "";
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("Mark Progress",
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RadioListTile<String>(
            value: "Improved",
            groupValue: selected,
            onChanged: (v) => setState(() => selected = v!),
            title: Text("Hazard improved"),
          ),
          RadioListTile<String>(
            value: "Fully Resolved",
            groupValue: selected,
            onChanged: (v) => setState(() => selected = v!),
            title: Text("Fully resolved"),
          ),
          RadioListTile<String>(
            value: "No Progress",
            groupValue: selected,
            onChanged: (v) => setState(() => selected = v!),
            title: Text("No progress"),
          ),
        ],
      ),
      actions: [
        TextButton(
            child: const Text("Cancel"),
            onPressed: () => Navigator.pop(context, "")),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, selected),
          child: const Text("Submit"),
        )
      ],
    );
  }
}