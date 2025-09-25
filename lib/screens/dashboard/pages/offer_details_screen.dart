// lib/screens/dashboard/pages/offer_details_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/model/list_property.dart'; // For .capitalizeFirstLetter()

class OfferDetailsScreen extends StatelessWidget {
  // --- 2. ACCEPT THE DYNAMIC `Listing` OBJECT ---
  // This object represents the "offer" from a seller.
  final Listing offerItem;

  const OfferDetailsScreen({super.key, required this.offerItem});

  @override
  Widget build(BuildContext context) {
    // A real distance calculation would require the buyer's request location.
    // For now, this is a placeholder.
    const String distance = "Details Below";

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('Offer Details',
            style: GoogleFonts.poppins(
                color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: ListView(
        padding:
            const EdgeInsets.only(bottom: 100), // Space for the floating button
        children: [
          _buildImageCarousel(context),
          _buildDetailsCard(context, distance),
          _buildSellerInfoCard(context),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: ElevatedButton.icon(
          icon: const Icon(Icons.phone_in_talk_outlined),
          label:
              Text('Contact Seller', style: GoogleFonts.poppins(fontSize: 16)),
          onPressed: () {
            // TODO: Implement contact logic (e.g., using url_launcher to call offerItem.sellerMobile)
          },
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  Widget _buildImageCarousel(BuildContext context) {
    // --- 3. USE DYNAMIC IMAGES FROM THE `Listing` OBJECT ---
    final List<String> images = offerItem.images?.isNotEmpty ?? false
        ? offerItem.images!
            .map((imgPath) =>
                'https://darkorchid-capybara-118228.hostingersite.com/public/storage/$imgPath')
            .toList()
        : []; // Start with an empty list if no images

    if (images.isEmpty) {
      return Container(
        height: 250,
        color: Colors.grey.shade300,
        child: Center(
            child: Icon(Icons.image_not_supported_outlined,
                color: Colors.white, size: 60)),
      );
    }
    return SizedBox(
      height: 250,
      child: PageView.builder(
        itemCount: images.length,
        itemBuilder: (context, index) {
          return Image.network(
            images[index],
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const Center(child: CircularProgressIndicator());
            },
            errorBuilder: (context, error, stackTrace) => const Center(
                child: Icon(Icons.error_outline, color: Colors.red)),
          );
        },
      ),
    );
  }

  Widget _buildDetailsCard(BuildContext context, String distance) {
    // Helper to get a title from the listing
    String getTitleForListing(Listing item) {
      if (item.vehicleBrand != null && item.vehicleBrand!.isNotEmpty) {
        return "${item.vehicleBrand} ${item.modelYear ?? ''}".trim();
      }
      return item.description ?? 'Listing';
    }

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- 4. USE DYNAMIC DATA FOR ALL FIELDS ---
          Text(
            getTitleForListing(offerItem),
            style:
                GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            "₹ ${offerItem.price?.toStringAsFixed(2) ?? 'N/A'}",
            style: GoogleFonts.poppins(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade700),
          ),
          const Divider(height: 24),
          _buildDetailRow(Icons.social_distance_outlined, 'Distance', distance),
          _buildDetailRow(
              Icons.category_outlined,
              'Type',
              offerItem.propertyType
                  .replaceAll('_', ' ')
                  .capitalizeFirstLetter()),
          _buildDetailRow(
              Icons.location_on_outlined, 'Location', offerItem.address),
          const Divider(height: 24),
          Text(
            'Seller Message:',
            style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade600),
          ),
          const SizedBox(height: 8),
          Text(
            offerItem.description ?? 'No message provided.',
            style: GoogleFonts.poppins(
                fontSize: 15, height: 1.5, color: Colors.black87),
          ),
        ],
      ),
    );
  }

  Widget _buildSellerInfoCard(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Seller Information',
            style:
                GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const Divider(height: 24),
          // --- 5. USE DYNAMIC SELLER DATA FROM THE `Listing` OBJECT ---
          _buildDetailRow(Icons.person_outline, 'Name', offerItem.sellerName),
          _buildDetailRow(
              Icons.home_outlined, 'Address', offerItem.sellerAddress ?? 'N/A'),
          _buildDetailRow(Icons.group_work_outlined, 'Caste',
              offerItem.sellerCaste ?? 'N/A'),
          _buildDetailRow(Icons.temple_hindu_outlined, 'Religion',
              offerItem.sellerReligion ?? 'N/A'),
          _buildDetailRow(Icons.flag_outlined, 'Nationality',
              offerItem.sellerNationality ?? 'N/A'),
          _buildDetailRow(
              Icons.phone_outlined, 'Mobile Number', offerItem.sellerMobile),
        ],
      ),
    );
  }

  // Helper widget for consistent detail rows
  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                  fontSize: 14, color: Colors.grey.shade700),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
