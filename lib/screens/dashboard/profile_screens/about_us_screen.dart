import 'package:flutter/material.dart';

// --- Mocked Constants for a runnable example ---
// In your project, you would use your actual AppColors.
class AppColors {
  static const Color primary = Colors.blue; // Example color
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMedium = Color(0xFF6B7280);
  static const Color bgLight = Color(0xFFF9FAFB);
}
// --- End of Mocked Code ---

class AboutUsScreen extends StatelessWidget {
  const AboutUsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('About VLX'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Colors.grey[200],
            height: 1.0,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: [
          // --- Header Section ---
          const Icon(
            Icons.handshake_outlined,
            size: 64,
            color: AppColors.primary,
          ),
          const SizedBox(height: 16),
          const Text(
            'Connecting Communities',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'VLX is the ultimate platform designed to seamlessly connect property owners and customers for buying, selling, and renting.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textMedium,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 32),
          const Divider(),
          const SizedBox(height: 32),

          // --- Features Section ---
          const Text(
            'What You Can Find on VLX',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 20),
          const _FeatureTile(
            icon: Icons.house_siding,
            title: 'Properties for Sale',
            subtitle: 'Buy and sell residential or commercial properties.',
          ),
          const _FeatureTile(
            icon: Icons.apartment,
            title: 'Rentals & Hostels',
            subtitle: 'Find rental homes, apartments, PGs, and hostels.',
          ),
          const _FeatureTile(
            icon: Icons.pets,
            title: 'Domestic Animals',
            subtitle: 'Connect with sellers of various domestic animals.',
          ),
          const _FeatureTile(
            icon: Icons.directions_car,
            title: 'Vehicles',
            subtitle:
                'Browse listings for two-wheelers, three-wheelers, and more.',
          ),
          const SizedBox(height: 32),

          // --- Our Role Clarification Section ---
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.primary.withOpacity(0.2)),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: AppColors.primary,
                  size: 32,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Our Role is Simple: We Connect You',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'VLX provides a platform for buyers and sellers to find each other. We are not involved in any deals, negotiations, or payments. Our goal is to make the initial connection as easy as possible.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textMedium,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          // --- Footer Section ---
          Text(
            'Version 1.0.0',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            '© 2025 VLX. All rights reserved.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}

// A reusable widget for displaying each feature in a clean format.
class _FeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 28,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
