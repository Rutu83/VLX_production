// lib/screens/vehicle/vehicle_type_selection_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vlx_property/screens/vehicle/add_vehicle_form_screen.dart';
import 'package:vlx_property/screens/vehicle/add_vehicle_request_form_screen.dart';
import 'package:vlx_property/utils/enums.dart';

class VehicleTypeSelectionScreen extends StatelessWidget {
  final UserRole userRole;
  const VehicleTypeSelectionScreen({super.key, required this.userRole});

  @override
  Widget build(BuildContext context) {
    final bool isBuyer = userRole == UserRole.customer;
    final String title = isBuyer
        ? "What are you looking to buy?"
        : "What are you looking to sell?";
    final String subtitle = "Please select a vehicle category to get started.";

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Select Vehicle Type",
            style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: GoogleFonts.poppins(
                    fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(subtitle,
                style:
                    GoogleFonts.poppins(fontSize: 16, color: Colors.grey[600])),
            const SizedBox(height: 30),

            // --- NEW LAYOUT: ROW FOR THE FIRST TWO CARDS ---
            Row(
              children: [
                // Expanded makes each card take up half the available space
                Expanded(
                  child: _buildSquareCategoryCard(
                    icon: Icons.two_wheeler_rounded,
                    title: '2 / 3 Wheeler',
                    subtitle: 'Bikes, Rickshaws',
                    gradient: const LinearGradient(colors: [
                      Color(0xFF6A5AE0),
                      Color(0xFF8879E8)
                    ]), // Purple
                    onTap: () => _navigateToForm(
                        context, VehicleType.twoAndThreeWheeler),
                  ),
                ),
                const SizedBox(width: 16), // Spacing between the cards
                Expanded(
                  child: _buildSquareCategoryCard(
                    icon: Icons.directions_car_filled,
                    title: '4 Wheeler /Car Segments',
                    subtitle: 'Cars, SUVs',
                    gradient: const LinearGradient(colors: [
                      Color(0xFFFA8B57),
                      Color(0xFFFFB08E)
                    ]), // Orange
                    onTap: () =>
                        _navigateToForm(context, VehicleType.fourWheeler),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16), // Spacing below the row

            // --- NEW LAYOUT: FULL-WIDTH CARD FOR "OTHER VEHICLES" ---
            _buildFullWidthCategoryCard(
              icon: Icons.agriculture_rounded,
              title: 'Other Vehicles',
              subtitle: 'Tractors, Commercial Vehicles',
              gradient: const LinearGradient(
                colors: [Color(0xFF4DB6AC), Color(0xFF00796B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              onTap: () => _navigateToForm(context, VehicleType.other),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToForm(BuildContext context, VehicleType vehicleType) {
    if (userRole == UserRole.customer) {
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                AddVehicleRequestFormScreen(initialType: vehicleType),
          ));
    } else {
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddVehicleFormScreen(initialType: vehicleType),
          ));
    }
  }

  /// Helper for the two square, gradient-style cards at the top.
  Widget _buildSquareCategoryCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return AspectRatio(
      aspectRatio: 0.9, // Maintain a square-like shape
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                    color: gradient.colors.last.withOpacity(0.4),
                    blurRadius: 10,
                    offset: const Offset(0, 5))
              ]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              CircleAvatar(
                  radius: 28,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  child: Icon(icon, color: Colors.white, size: 28)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 14, height: 1.3)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Helper for the new full-width, reduced-height card at the bottom.
  Widget _buildFullWidthCategoryCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: gradient.colors.last.withOpacity(0.4),
                  blurRadius: 10,
                  offset: const Offset(0, 5))
            ]),
        child: Row(
          children: [
            CircleAvatar(
                radius: 28,
                backgroundColor: Colors.white.withOpacity(0.2),
                child: Icon(icon, color: Colors.white, size: 28)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          fontSize: 14, color: Colors.white)),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.grey[600], size: 16),
          ],
        ),
      ),
    );
  }
}
