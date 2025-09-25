import 'package:flutter/material.dart';

// --- Mocked Constants for a runnable example ---
class AppColors {
  static const Color primary = Colors.blue; // Example color
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMedium = Color(0xFF6B7280);
}
// --- End of Mocked Code ---

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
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
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
        children: [
          Text(
            'Last Updated: 20 July 2024', // Use a real date
            style: TextStyle(
                color: AppColors.textMedium, fontStyle: FontStyle.italic),
          ),
          SizedBox(height: 16),
          _PolicySection(
            title: '1. Introduction',
            content:
                'Welcome to VLX. This Privacy Policy explains how we collect, use, disclose, and safeguard your information when you use our mobile application. VLX is a platform designed to connect users for the purpose of buying, selling, and renting properties, vehicles,domestic animals many other things and service. Your privacy is of utmost importance to us.',
          ),
          _PolicySection(
            title: '2. Information We Collect',
            content:
                'We may collect information about you in a variety of ways. The information we may collect on the App includes:',
            points: [
              'Personal Data: Personally identifiable information, such as your name, phone number, and email address, that you voluntarily give to us when you register with the App.',
              'Listing Data: Information you provide when creating a listing, including property details, descriptions, photographs, price, and location.',
              'Location Data: We may request access or permission to and track location-based information from your mobile device to provide location-based services, such as showing you nearby listings.',
              'Usage Data: Information automatically collected when you access the App, such as your IP address, browser type, operating system, and the pages of our App that you visit.',
            ],
          ),
          _PolicySection(
            title: '3. How We Use Your Information',
            content:
                'Having accurate information about you permits us to provide you with a smooth, efficient, and customized experience. Specifically, we use information collected about you via the App to:',
            points: [
              'Create and manage your account.',
              'Facilitate the connection between buyers, sellers, renters, and property owners.',
              'Display your listings to other users.',
              'Enable user-to-user communications after a connection is approved.',
              'Notify you of relevant listings or requests based on your preferences and location.',
              'Monitor and analyze usage and trends to improve your experience with the App.',
            ],
          ),
          _PolicySection(
            title: '4. How We Share Your Information',
            content:
                'Your privacy is critical. We only share information under the following circumstances:',
            points: [
              'To Connect Sellers and Buyers: To help you buy or sell, we share contact information only after you agree to connect. When a buyer sends a request to a seller, or a seller approves a buyer\'s request, we share the phone numbers of both users so they can communicate. Until then, your number is kept private.',
              'For Legal Reasons: We may share information if required by law or a legal process.',
            ],
          ),
          _PolicySection(
            title: '5. Our Role & User Responsibility',
            content:
                'It is essential to understand the scope of the VLX service:',
            points: [
              'VLX is a Technology Platform Only: Our service is limited to providing a platform that connects users. We do not own, manage, or inspect any of the properties, vehicles, or animals listed.',
              'No Involvement in Transactions: VLX is not a party to any agreement, deal, or transaction between users. We are not involved in payments, negotiations, or the exchange of goods or services.',
              'User Discretion is Final: The decision to offer, accept, sell, buy, or rent a property is the sole and independent right of each user. VLX does not influence these decisions.',
              'Due Diligence is Your Responsibility: It is the sole responsibility of the customer to conduct all necessary background checks, document verification, and other legal and safety checks before entering into any transaction.',
            ],
          ),
          _PolicySection(
            title: '6. Platform Fees',
            content:
                'Any applicable platform service fees are for the use of the VLX platform to establish a connection. All fees paid to VLX are non-refundable, regardless of the outcome of any subsequent interaction between users.',
          ),
          _PolicySection(
            title: '7. Data Security',
            content:
                'We use administrative, technical, and physical security measures to help protect your personal information. While we have taken reasonable steps to secure the personal information you provide to us, please be aware that no security measures are perfect or impenetrable.',
          ),
          _PolicySection(
            title: '8. Children\'s Privacy',
            content:
                'Our services are not intended for use by children under the age of 18. We do not knowingly collect personal information from children under 18. If we become aware that we have collected such information, we will take steps to delete it.',
          ),
          _PolicySection(
            title: '9. Governing Law and Jurisdiction',
            content:
                'This Privacy Policy and any dispute arising out of or in connection with it shall be governed by the laws of India. You agree that the courts in Palanpur, Gujarat, India will have exclusive jurisdiction over any legal proceedings.',
          ),
          _PolicySection(
            title: '10. Contact Us',
            content:
                'If you have questions or comments about this Privacy Policy, please contact us at: [Your Support Email Address]',
          ),

          // Add some space before the footer
          const SizedBox(height: 32.0),

          // --- THIS IS THE NEW COPYRIGHT FOOTER ---
          Center(
            child: Text(
              // The © symbol, current year, company name, and standard text.
              '© ${DateTime.now().year} VLX. All rights reserved.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.0,
                color: Colors.grey[600], // Muted color for footer text
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Helper widget for a main section (Title + Content + optional bullet points)
class _PolicySection extends StatelessWidget {
  final String title;
  final String content;
  final List<String>? points;

  const _PolicySection({
    required this.title,
    required this.content,
    this.points,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: TextStyle(
              fontSize: 15,
              color: AppColors.textMedium,
              height: 1.6,
            ),
          ),
          if (points != null && points!.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...points!.map((point) => _PolicyPoint(text: point)).toList(),
          ],
        ],
      ),
    );
  }
}

// Helper widget for a single bullet point
class _PolicyPoint extends StatelessWidget {
  final String text;
  const _PolicyPoint({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, left: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  ',
              style: TextStyle(fontSize: 15, color: AppColors.textMedium)),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                color: AppColors.textMedium,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
