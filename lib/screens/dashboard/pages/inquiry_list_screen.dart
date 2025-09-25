import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/pending_inquery_model.dart';
import 'package:vlx_property/network/rest_api.dart'; // Import for consistent font

// 1. DATA MODEL: Expanded to include more details
class CustomerInquiry {
  final String customerName;
  final String date;
  final String address; // Changed from location
  final String message;
  final String caste;
  final String religion;
  final String contactNumber;
  bool isApproved;

  CustomerInquiry({
    required this.customerName,
    required this.date,
    required this.address,
    required this.message,
    required this.caste,
    required this.religion,
    required this.contactNumber,
    this.isApproved = false,
  });
}

class InquiryListScreen extends StatefulWidget {
  // --- 2. ACCEPT THE DYNAMIC `PendingInquiry` OBJECT ---
  // This object contains both your listing and the list of buyer requests for it.
  final PendingInquiry inquiryData;

  const InquiryListScreen({super.key, required this.inquiryData});

  @override
  State<InquiryListScreen> createState() => _InquiryListScreenState();
}

class _InquiryListScreenState extends State<InquiryListScreen> {
  // The list of inquiries is now managed directly from the passed object
  late List<BuyerRequest> _inquiries;

  // A local map to track the UI state (approved/rejected) without modifying the original data
  Map<int, String> _inquiryStatusMap = {};

  final Color primaryColor = Colors.blue.shade700;

  @override
  void initState() {
    super.initState();
    _inquiries = widget.inquiryData.inquiries;
  }

  /// Handles the Approve/Reject action for a specific inquiry.
  void _handleAction(int buyerRequestId, String status) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await actionInquiry(
          widget.inquiryData.property.id, buyerRequestId, status);
      toast("Action successful!",
          bgColor: status == 'approved' ? Colors.green : Colors.orange);

      // Update the local UI state to reflect the change immediately
      setState(() {
        _inquiryStatusMap[buyerRequestId] = status;
      });
    } catch (e) {
      toast("Action failed: ${e.toString()}", bgColor: Colors.red);
    } finally {
      if (mounted) Navigator.of(context).pop(); // Close loading dialog
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
        title: Text(
          // Use the dynamic property name
          'Inquiries for ${widget.inquiryData.property.description ?? 'Your Listing'}',
          style: GoogleFonts.poppins(
              color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 16),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        centerTitle: true,
      ),
      body: _inquiries.isEmpty
          ? Center(
              child: Text("No inquiries found for this listing.",
                  style: GoogleFonts.poppins()))
          : ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _inquiries.length,
              itemBuilder: (context, index) {
                return _buildInquiryCard(context, _inquiries[index]);
              },
            ),
    );
  }

  Widget _buildInquiryCard(BuildContext context, BuyerRequest inquiry) {
    // Check the local map for the current status of this inquiry
    final String currentStatus = _inquiryStatusMap[inquiry.id] ?? 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 16.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        // --- 3. SWITCH UI BASED ON THE ACTION TAKEN ---
        child: currentStatus == 'approved'
            ? _buildApprovedState(context, inquiry)
            : _buildPendingState(context, inquiry),
      ),
    );
  }

  // UI for a PENDING inquiry
  Widget _buildPendingState(BuildContext context, BuyerRequest inquiry) {
    return Padding(
      key: ValueKey('pending_${inquiry.id}'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: primaryColor.withOpacity(0.1),
                child: Text(inquiry.requesterName[0],
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold, color: primaryColor)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(inquiry.requesterName,
                        style: GoogleFonts.poppins(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    Text('New Inquiry',
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.grey.shade600)),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 24),
          _buildInfoRow(
              Icons.comment_outlined, 'Message', inquiry.details ?? 'N/A'),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              OutlinedButton(
                onPressed: () => _handleAction(inquiry.id, 'rejected'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red.shade700,
                  side: BorderSide(color: Colors.red.shade200),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Reject', style: GoogleFonts.poppins()),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _handleAction(inquiry.id, 'approved'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade600,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: Text('Approve', style: GoogleFonts.poppins()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // UI for an inquiry you have just APPROVED
  Widget _buildApprovedState(BuildContext context, BuyerRequest inquiry) {
    return Padding(
      key: ValueKey('approved_${inquiry.id}'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: Colors.green.shade50,
                child: Text(inquiry.requesterName[0],
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade800)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(inquiry.requesterName,
                        style: GoogleFonts.poppins(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    Text('Request Approved',
                        style: GoogleFonts.poppins(
                            fontSize: 12, color: Colors.green.shade700)),
                  ],
                ),
              ),
              Icon(Icons.check_circle, color: Colors.green.shade600, size: 28),
            ],
          ),
          const Divider(height: 24),
          _buildInfoRow(
              Icons.phone_outlined,
              'Contact',
              inquiry.requesterMobile ??
                  'N/A'), // Assuming requesterMobile is in BuyerRequest model
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.phone_in_talk_outlined),
              label: Text('Contact Customer', style: GoogleFonts.poppins()),
              onPressed: () {
                // TODO: Add contact logic e.g., using url_launcher package
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          )
        ],
      ),
    );
  }

  // Helper for info rows
  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.grey.shade600, size: 18),
        const SizedBox(width: 10),
        Text('$label:',
            style:
                GoogleFonts.poppins(color: Colors.grey.shade700, fontSize: 14)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.black87,
                fontSize: 14),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
