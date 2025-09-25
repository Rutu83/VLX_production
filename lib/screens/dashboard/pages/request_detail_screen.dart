import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/utils/colors.dart'; // For primaryColor

class RequestDetailScreen extends StatelessWidget {
  final BuyerRequest request;
  const RequestDetailScreen({super.key, required this.request});

  @override
  Widget build(BuildContext context) {
    String title =
        "Request for ${request.subType.replaceAll('_', ' ').capitalizeFirstLetter()}";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        surfaceTintColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: Text(
          'Request Details',
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Text(
              title,
              style: GoogleFonts.poppins(
                  fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildStatusBadge(request.status),
            const Divider(height: 32, thickness: 0.5),

            // --- *** NEW WIDGET FOR MATCH COUNT *** ---
            _buildMatchCountSection(context),
            const Divider(height: 32, thickness: 0.5),
            // --- *** END OF NEW WIDGET *** ---

            // Request Info Section
            _buildSectionTitle('Request Information'),
            _buildInfoRow(context, Icons.location_on_outlined,
                'Desired Location', request.address ?? 'Not specified'),
            if (request.details != null && request.details!.isNotEmpty)
              _buildInfoRow(
                  context, Icons.info_outline, 'Details', request.details!),
            if (request.commercialSubtype != null)
              _buildInfoRow(
                  context,
                  Icons.business_center_outlined,
                  'Commercial Type',
                  request.commercialSubtype!.capitalizeFirstLetter() ?? ''),

            const Divider(height: 32, thickness: 0.5),

            // Requester Details Section
            _buildSectionTitle('Your Submitted Details'),
            _buildInfoRow(
                context, Icons.person_outline, 'Name', request.requesterName),
            _buildInfoRow(context, Icons.phone_outlined, 'Mobile',
                request.requesterMobile ?? 'N/A'),
            _buildInfoRow(context, Icons.home_work_outlined, 'Address',
                request.requesterAddress ?? 'N/A'),
            if (request.requesterCaste != null &&
                request.requesterCaste!.isNotEmpty)
              _buildInfoRow(context, Icons.group_work_outlined, 'Caste',
                  request.requesterCaste!),
            if (request.requesterReligion != null &&
                request.requesterReligion!.isNotEmpty)
              _buildInfoRow(context, Icons.temple_hindu_outlined, 'Religion',
                  request.requesterReligion!),
            _buildInfoRow(context, Icons.flag_outlined, 'Nationality',
                request.requesterNationality ?? 'N/A'),
          ],
        ),
      ),
    );
  }

  // --- *** NEW HELPER WIDGET FOR MATCHES *** ---
  Widget _buildMatchCountSection(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: primaryColor.withOpacity(0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: primaryColor.withOpacity(0.2))),
      child: Row(
        children: [
          Icon(Icons.sync_alt_rounded, color: primaryColor, size: 32),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Potential Matches Found',
                style: GoogleFonts.poppins(
                  color: Colors.grey.shade700,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${request.matchesCount}',
                style: GoogleFonts.poppins(
                  color: primaryColor,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  // --- *** END OF NEW HELPER WIDGET *** ---

  // --- HELPER WIDGETS (copied and adapted for consistency) ---

  Widget _buildInfoRow(
      BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: primaryColor, size: 22),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(
                      color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 2),
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(title,
          style:
              GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status.toLowerCase()) {
      case 'approved':
        color = Colors.green.shade600;
        break;
      case 'pending':
        color = Colors.orange.shade700;
        break;
      case 'closed':
        color = Colors.red.shade700;
        break;
      default:
        color = Colors.grey.shade600;
    }
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(30)),
        child: Text(status.capitalizeFirstLetter(),
            style: GoogleFonts.poppins(
                color: color, fontWeight: FontWeight.bold, fontSize: 12)));
  }
}
