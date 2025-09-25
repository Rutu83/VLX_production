// lib/screens/approved_request_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vlx_property/utils/enums.dart';

// --- NEW COMPREHENSIVE DATA MODEL ---
// This model can hold data from ANY of the forms. Most fields are nullable.
// (This is the same model now used by approved_request_detail_screen.dart)
class ApprovedRequestItem {
  // Customer Info
  final String customerName;
  final String customerMobile;
  final String? customerAddress;
  final String? customerCaste;
  final String? customerReligion;
  final String? customerNationality;
  final String? message;

  // Listing Info
  final String propertyItemName;
  final CategoryType propertyCategory;
  final String approvalDate;
  final String? locationAddress;
  final String? description;
  final List<String>? photoUrls;
  final double? price;

  // Property Specific
  final PropertyCondition? condition;
  final CommercialSubType? commercialType;
  final double? areaSqFt;
  final double? areaAcre;

  // Rental Specific
  final double? approxRent;
  final int? numPersons;
  final String? purpose;

  // PG/Hostel Specific
  final double? approxFees;

  // Vehicle Specific
  final String? company;
  final int? modelYear;
  final int? kilometers;
  final String? vehicleNumber;
  final FuelType? fuelType;
  final OwnerNumber? ownerNumber;

  ApprovedRequestItem({
    required this.customerName,
    required this.customerMobile,
    required this.propertyItemName,
    required this.propertyCategory,
    required this.approvalDate,
    this.customerAddress,
    this.customerCaste,
    this.customerReligion,
    this.customerNationality,
    this.message,
    this.locationAddress,
    this.description,
    this.photoUrls,
    this.price,
    this.condition,
    this.commercialType,
    this.areaSqFt,
    this.areaAcre,
    this.approxRent,
    this.numPersons,
    this.purpose,
    this.approxFees,
    this.company,
    this.modelYear,
    this.kilometers,
    this.vehicleNumber,
    this.fuelType,
    this.ownerNumber,
  });
}

class ApprovedRequestDetailScreen extends StatelessWidget {
  final ApprovedRequestItem approvedRequest;

  const ApprovedRequestDetailScreen({super.key, required this.approvedRequest});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Approved Request',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: Colors.black)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Customer Details'),
            _buildCustomerDetailsCard(),
            const SizedBox(height: 24),
            _buildSectionTitle('Listing Details'),
            _buildListingDetailsCard(),
            // Conditionally show photos if they exist
            if (approvedRequest.photoUrls != null &&
                approvedRequest.photoUrls!.isNotEmpty) ...[
              const SizedBox(height: 24),
              _buildSectionTitle('Photos'),
              _buildPhotoGrid(approvedRequest.photoUrls!),
            ],
            const SizedBox(height: 30),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(title,
          style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87)),
    );
  }

  Widget _buildCustomerDetailsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 4))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            _buildInfoRow(
                Icons.person_outline, 'Name', approvedRequest.customerName),
            const Divider(height: 24),
            _buildInfoRow(
                Icons.phone_outlined, 'Mobile', approvedRequest.customerMobile),
            if (approvedRequest.customerAddress != null) ...[
              const Divider(height: 24),
              _buildInfoRow(Icons.home_work_outlined, 'Address',
                  approvedRequest.customerAddress!),
            ],
            if (approvedRequest.customerCaste != null) ...[
              const Divider(height: 24),
              _buildInfoRow(Icons.group_outlined, 'Caste',
                  approvedRequest.customerCaste!),
            ],
            if (approvedRequest.customerReligion != null) ...[
              const Divider(height: 24),
              _buildInfoRow(Icons.mosque_outlined, 'Religion',
                  approvedRequest.customerReligion!),
            ],
            if (approvedRequest.customerNationality != null) ...[
              const Divider(height: 24),
              _buildInfoRow(Icons.flag_outlined, 'Nationality',
                  approvedRequest.customerNationality!),
            ],
            if (approvedRequest.message != null) ...[
              const Divider(height: 24),
              _buildMessageRow(
                  'Inquiry Message / Reason', approvedRequest.message!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildListingDetailsCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 15,
              offset: const Offset(0, 4))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Header of the card ---
            Row(
              children: [
                Icon(_getIconForCategory(approvedRequest.propertyCategory),
                    color: Colors.blue, size: 40),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(approvedRequest.propertyItemName,
                          style: GoogleFonts.poppins(
                              fontWeight: FontWeight.bold, fontSize: 17)),
                      Text(
                          _getStringForCategory(
                              approvedRequest.propertyCategory),
                          style:
                              GoogleFonts.poppins(color: Colors.grey.shade600)),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // --- Dynamically added details ---
            if (approvedRequest.locationAddress != null)
              _buildInfoRow(Icons.location_on_outlined, 'Location',
                  approvedRequest.locationAddress!),
            if (approvedRequest.price != null)
              _buildInfoRow(Icons.currency_rupee_rounded, 'Price',
                  '₹${approvedRequest.price!.toStringAsFixed(0)}'),
            if (approvedRequest.approxRent != null)
              _buildInfoRow(Icons.price_change_outlined, 'Approx. Rent',
                  '₹${approvedRequest.approxRent!.toStringAsFixed(0)} / month'),
            if (approvedRequest.approxFees != null)
              _buildInfoRow(Icons.receipt_long_outlined, 'Approx. Fees',
                  '₹${approvedRequest.approxFees!.toStringAsFixed(0)} / month'),
            if (approvedRequest.company != null)
              _buildInfoRow(
                  Icons.factory_outlined, 'Company', approvedRequest.company!),
            if (approvedRequest.modelYear != null)
              _buildInfoRow(Icons.calendar_today_outlined, 'Model Year',
                  approvedRequest.modelYear.toString()),
            if (approvedRequest.kilometers != null)
              _buildInfoRow(Icons.speed_outlined, 'KMs Driven',
                  '${approvedRequest.kilometers} km'),
            if (approvedRequest.fuelType != null)
              _buildInfoRow(Icons.local_gas_station_outlined, 'Fuel Type',
                  approvedRequest.fuelType!.name.toUpperCase()),
            if (approvedRequest.ownerNumber != null)
              _buildInfoRow(Icons.switch_account_outlined, 'Owner',
                  '${approvedRequest.ownerNumber!.name} Owner'),
            if (approvedRequest.areaSqFt != null)
              _buildInfoRow(Icons.square_foot_outlined, 'Area',
                  '${approvedRequest.areaSqFt} sq.ft'),
            if (approvedRequest.areaAcre != null)
              _buildInfoRow(Icons.area_chart_outlined, 'Area',
                  '${approvedRequest.areaAcre} acre'),
            if (approvedRequest.numPersons != null)
              _buildInfoRow(Icons.groups_outlined, 'No. of Persons',
                  approvedRequest.numPersons.toString()),
            if (approvedRequest.description != null)
              _buildMessageRow('Description', approvedRequest.description!),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoGrid(List<String> photoUrls) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: photoUrls.length,
      itemBuilder: (context, index) {
        // In a real app, you'd use Image.network(photoUrls[index])
        // Here we use a placeholder.
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Container(
            color: Colors.grey.shade200,
            child: const Icon(Icons.image, color: Colors.grey),
          ),
        );
      },
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: const Icon(Icons.call_outlined),
            label: Text('Call Customer', style: GoogleFonts.poppins()),
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade200)),
                child: Text('Cancel Deal', style: GoogleFonts.poppins()),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white),
                child: Text('Mark as Finalized',
                    style: GoogleFonts.poppins(), textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(children: [
      Icon(icon, color: Colors.grey.shade600, size: 20),
      const SizedBox(width: 16),
      Text(label, style: GoogleFonts.poppins(color: Colors.grey.shade700)),
      const Spacer(),
      Expanded(
        flex: 2,
        child: Text(value,
            textAlign: TextAlign.end,
            style:
                GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15)),
      )
    ]);
  }

  Widget _buildMessageRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.message_outlined, color: Colors.grey.shade600, size: 20),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(color: Colors.grey.shade700)),
              const SizedBox(height: 4),
              Text(
                '"$value"',
                style: GoogleFonts.poppins(
                    fontStyle: FontStyle.italic,
                    color: Colors.black87,
                    height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  IconData _getIconForCategory(CategoryType category) {
    switch (category) {
      case CategoryType.realEstate:
        return Icons.apartment_rounded;
      case CategoryType.vehicle:
        return Icons.directions_car_filled_rounded;
      case CategoryType.rent:
        return Icons.real_estate_agent_rounded;
      case CategoryType.pgHostel:
        return Icons.bed_rounded;
      default:
        return Icons.category;
    }
  }

  String _getStringForCategory(CategoryType category) {
    switch (category) {
      case CategoryType.realEstate:
        return 'Real Estate';
      case CategoryType.vehicle:
        return 'Vehicle';
      case CategoryType.rent:
        return 'Property for Rent';
      case CategoryType.pgHostel:
        return 'PG / Hostel';
      default:
        return 'General';
    }
  }
}
