// lib/screens/buyer_seller_selection_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart'; // Import Google Fonts
import 'package:vlx_property/screens/property/add_property_form_screen.dart';
import 'package:vlx_property/screens/property/property_request_form_screen.dart';
import 'package:vlx_property/utils/enums.dart';

// --- APP COLORS FOR CONSISTENCY ---
class AppColors {
  static const Color primary = Color(0xFF6C63FF);
  static const Color accent = Color(0xFFFFC107);
}

class BuyerSellerSelectionScreen extends StatelessWidget {
  final UserRole userRole;
  const BuyerSellerSelectionScreen({super.key, required this.userRole});

  @override
  Widget build(BuildContext context) {
    // Responsive calculations
    final screenWidth = MediaQuery.of(context).size.width;
    final double headlineSize = (screenWidth * 0.065).clamp(22.0, 28.0);
    final double bodySize = (screenWidth * 0.04).clamp(15.0, 18.0);
    final double childAspectRatio = screenWidth < 360 ? 0.85 : 0.9;

    // Dynamic content logic (no changes needed)
    final bool isBuyer = userRole == UserRole.customer;
    final String title =
        isBuyer ? "You're exploring as a Buyer" : "You're listing as a Seller";
    final String subtitle = isBuyer
        ? "Let's find your next property. What type are you interested in?"
        : "Ready to list your property? Choose a category to begin.";

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 20),
                // --- STYLED BACK BUTTON ---
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    icon: const Icon(Icons.arrow_back, size: 20),
                    label: Text('Back', style: GoogleFonts.poppins()),
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      backgroundColor: AppColors.primary.withOpacity(0.1),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // --- DYNAMIC & RESPONSIVE TEXT ---
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: headlineSize,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: GoogleFonts.poppins(
                    fontSize: bodySize,
                    color: Colors.grey.shade600,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 40),

                // --- RESPONSIVE GRID VIEW ---
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: childAspectRatio,
                  children: [
                    _buildPropertyTypeCard(
                      context: context,
                      icon: Icons.home_work_outlined,
                      title: 'Residential',
                      subtitle: 'Houses, apartments, villas',
                      gradient: LinearGradient(colors: [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.7)
                      ]),
                      onTap: () =>
                          _navigateToForm(context, PropertyType.residential),
                    ),
                    _buildPropertyTypeCard(
                      context: context,
                      icon: Icons.apartment_rounded,
                      title: 'Commercial',
                      subtitle: 'Offices, shops, warehouses',
                      gradient: LinearGradient(
                          colors: [AppColors.accent, Colors.orange.shade700]),
                      onTap: () =>
                          _navigateToForm(context, PropertyType.commercial),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- HELPER METHODS ---

  // Navigation logic (no changes needed)
  void _navigateToForm(BuildContext context, PropertyType propertyType) {
    if (userRole == UserRole.customer) {
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PropertyRequestFormScreen(initialType: propertyType),
          ));
    } else {
      Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AddPropertyFormScreen(initialType: propertyType),
          ));
    }
  }

  // --- FULLY RESPONSIVE CARD WIDGET ---
  Widget _buildPropertyTypeCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;

    // Responsive sizes for card content
    final double cardTitleSize = (screenWidth * 0.048).clamp(18.0, 22.0);
    final double cardSubtitleSize = (screenWidth * 0.035).clamp(13.0, 15.0);
    final double cardIconSize = (screenWidth * 0.07).clamp(28.0, 32.0);
    final double avatarRadius = (screenWidth * 0.075).clamp(28.0, 34.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
            gradient: gradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 5))
            ]),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            CircleAvatar(
                radius: avatarRadius, // Responsive
                backgroundColor: Colors.white.withOpacity(0.2),
                child: Icon(icon, color: Colors.white, size: cardIconSize)),
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: cardTitleSize,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: GoogleFonts.poppins(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: cardSubtitleSize,
                        height: 1.3)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
