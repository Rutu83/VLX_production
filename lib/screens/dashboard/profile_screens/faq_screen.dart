import 'package:flutter/material.dart';

// --- Mocked Constants & Widgets for a runnable example ---
// In your project, you would import your actual files.
class AppColors {
  static const Color primary = Colors.blue; // Example color
  static const Color textDark = Color(0xFF1F2937);
  static const Color textMedium = Color(0xFF6B7280);
  static const Color bgLight = Color(0xFFF9FAFB);
}

// A simple replacement for your PrimaryButton for this example
class PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final Color backgroundColor;

  const PrimaryButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.backgroundColor = AppColors.primary,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: backgroundColor,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        minimumSize: const Size(double.infinity, 50),
      ),
      child: Text(text),
    );
  }
}
// --- End of Mocked Code ---


class FAQScreen extends StatelessWidget {
  const FAQScreen({Key? key}) : super(key: key);

  // Updated and more comprehensive FAQ items based on your app's functionality and privacy policy.
  final List<Map<String, String>> _faqItems = const [
    {
      'title': 'What is VLX?',
      'content': 'VLX is a technology platform designed to connect users. Our goal is to make it easy for you to find, buy, sell, or rent various items like properties, vehicles, and domestic animals, or to find services and accommodations like PG/Hostels.',
    },
    {
      'title': 'How does VLX protect my privacy?',
      'content': 'Your privacy is our priority. Your personal contact information (like your phone number) is kept private until you explicitly approve a connection request from another user. We only share contact details between a buyer and a seller after the seller has approved the buyer\'s inquiry.',
    },
    {
      'title': 'How do I list my item (property, vehicle, etc.)?',
      'content': '1. From the Home screen, select the category for your item (e.g., Vehicle).\n2. Choose the option to "Sell" or "List".\n3. Fill in all the required details, including a description, price, and clear photos.\n4. Submit your listing. You can manage all your active listings from the "My Property" tab.',
    },
    {
      'title': 'How do I contact a seller?',
      'content': '1. Find an item you are interested in.\n2. Tap the "Request" or "Inquire" button on the listing page.\n3. The seller will receive your request.\n4. Once the seller approves your request, their contact information will be shared with you in the "Requests" tab, and you can communicate with them directly.',
    },
    {
      'title': 'What is VLX\'s role in transactions?',
      'content': 'VLX acts ONLY as a connection platform. We do not participate in any part of the transaction, negotiation, or payment process. We do not own, inspect, or guarantee any of the items listed on the app.',
    },
    {
      'title': 'Who is responsible for verifying items and documents?',
      'content': 'The user is solely responsible. It is your duty to perform all necessary checks, including document verification, background checks, and physical inspection of the item (property, vehicle, etc.) before finalizing any deal. VLX does not perform these checks.',
    },
    {
      'title': 'Are there any fees for using the platform?',
      'content': 'Any applicable service fees are for using the VLX platform to establish a connection between users. Please note that all platform fees paid to VLX are non-refundable, regardless of the outcome of your interaction with the other user.',
    },
    {
      'title': 'How do I report a problem or a suspicious user?',
      'content': 'If you encounter an issue with a listing or a user, you can use the "Report" feature available on the listing or user profile. Our team will review the report and take appropriate action. Your feedback helps keep the community safe.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Help Center'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        // Add a subtle border to the bottom of the AppBar
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Colors.grey[200],
            height: 1.0,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20.0),
        children: [
          // Header Card
          const _HeaderCard(),
          const SizedBox(height: 24),

          // Dynamically generated list of FAQ items
          ..._faqItems.map((faq) {
            return _FaqTile(
              question: faq['title']!,
              answer: faq['content']!,
            );
          }).toList(),

          const SizedBox(height: 24),

          // "Still have questions?" Card
          const _ContactSupportCard(),
        ],
      ),
    );
  }
}

// A custom widget for each expandable FAQ item
class _FaqTile extends StatelessWidget {
  final String question;
  final String answer;

  const _FaqTile({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.bgLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ExpansionTile(
        // Remove the default borders
        shape: const Border(),
        collapsedShape: const Border(),
        // Add padding for the title
        tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        title: Text(
          question,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textDark,
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Text(
              answer,
              style: TextStyle(
                color: AppColors.textMedium,
                fontSize: 14,
                height: 1.6, // Improved line spacing for readability
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// A widget for the header card
class _HeaderCard extends StatelessWidget {
  const _HeaderCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Frequently Asked Questions',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Find answers to common questions about using the VLX platform. If you can\'t find what you\'re looking for, feel free to contact our support team below.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textMedium,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// A widget for the contact support card
class _ContactSupportCard extends StatelessWidget {
  const _ContactSupportCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.support_agent,
            size: 48,
            color: AppColors.primary,
          ),
          const SizedBox(height: 16),
          const Text(
            'Still have questions?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Our support team is ready to help. We typically respond within 24 hours.',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textMedium,
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            text: 'Contact Support',
            onPressed: () {
              // TODO: Implement a way to contact support, e.g., using url_launcher to open an email client.
              // For example: launchUrl(Uri.parse('mailto:support@vlxapp.com'));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Contact us at: support@example.com'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: AppColors.primary,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}