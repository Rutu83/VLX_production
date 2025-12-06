// lib/screens/dashboard/profile_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/about_us_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/change_password_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/edit_profile_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/faq_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/help_support_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/privacy_policy_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/share_app.dart';
import 'package:vlx_property/utils/colors.dart';

import '../profile_screens/submit_query_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;

  bool _isLoading = true;
  int? _referralCount;
  int? _totalPoints;
  bool _isLoadingWallet = true; // To show a loading indicator

  @override
  void initState() {
    super.initState();
    _fetchReferralData(); // Call the data fetching method
  }

  Future<void> _fetchReferralData() async {
    try {
      setState(() => _isLoading = true);
      // Call the API function from rest_api.dart
      final responseData = await getReferralData();

      // Extract the count from the nested JSON structure
      // 'data' -> 'total_referrals'
      final int count = responseData['data']['total_referrals'];

      // Calculate points based on the business logic (1 referral = 10 points)
      final int points = count * 10;

      // Check if the widget is still mounted before calling setState
      if (mounted) {
        setState(() {
          _referralCount = count;
          _totalPoints = points;
          _isLoadingWallet = false; // Stop loading
          setState(() => _isLoading = false);
        });
      }
    } catch (e) {
      log('Error fetching referral data: $e'); // For debugging
      if (mounted) {
        setState(() {
          // On error, you can set values to 0 or handle it as you see fit
          _referralCount = 0;
          _totalPoints = 0;
          _isLoadingWallet = false; // Stop loading even on error
        });
      }
    }
  }

  /// --- LOGOUT LOGIC ---
  void _handleLogout() async {
    showConfirmDialogCustom(
      context,
      title: "Are you sure you want to log out?",
      positiveText: "Log Out",
      negativeText: "Cancel",
      onAccept: (contextDialog) async {
        await logoutUser();
      },
    );
  }

  /// --- LOGOUT LOGIC ---
  void _handleDeleteAccount() async {
    showConfirmDialogCustom(
      context,
      title: "Are you sure you want to delete your Account?",
      positiveText: "Confirm",
      negativeText: "Cancel",
      onAccept: (contextDialog) async {
        setState(() => _isLoading = true);
        try {
          await deleteAccount(appStore.userId.toString());
          toast("Listing deleted successfully", bgColor: Colors.green);
          await logoutUser();
        } catch (e) {
          toast("Failed to delete: ${e.toString()}", bgColor: Colors.red);
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Observer(
      builder: (_) {
        return Scaffold(
          // Use a slightly off-white background to make cards pop
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            title: Text('Profile',
                style: GoogleFonts.poppins(
                    color: Colors.black, fontWeight: FontWeight.bold)),
            backgroundColor: Colors.white,
            elevation: 0.5,
            centerTitle: true,
          ),
          body: _isLoading
              ? Center(child: CircularProgressIndicator(color: primaryColor))
              : SingleChildScrollView(
                  // Standardized padding for a consistent look
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 12),
                      _buildWalletCard(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Personal Information'),
                      const SizedBox(height: 12),
                      _buildInfoCard(),
                      const SizedBox(height: 24),
                      _buildSectionTitle('Settings & Preferences'),
                      const SizedBox(height: 12),
                      _buildSettingsList(),
                      const SizedBox(height: 24),
                      _buildLogoutButton(),

                    ],
                  ),
                ),
        );
      },
    );
  }

  /// Builds the top header with user details.
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 35,
            backgroundColor: Color(0xFFE3F2FD),
            child: Icon(Icons.person_outline_rounded,
                size: 35, color: Colors.blue),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appStore.name.validate(value: 'Guest User'),
                  style: GoogleFonts.poppins(
                    color: Colors.black87,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  appStore.email.validate(),
                  style: GoogleFonts.poppins(
                    color: Colors.grey.shade600,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                // --- NEW: Nicely designed referral code chip ---
                _buildReferralCodeChip(),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // --- NEW: Improved edit button design ---
          InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => const EditProfileScreen()),
              );
            },
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey.shade100,
              ),
              child: Icon(Icons.edit_outlined,
                  color: Colors.grey.shade700, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  /// --- NEW: Helper for the referral code chip ---
  /// Builds a tappable chip to display and copy the user's referral code.
  Widget _buildReferralCodeChip() {
    final String codeToCopy = appStore.refferCode.validate();
    final bool hasCode = codeToCopy.isNotEmpty && codeToCopy != 'N/A';

    return GestureDetector(
      onTap: !hasCode
          ? null // Disable tap if there's no valid code
          : () {
              Clipboard.setData(ClipboardData(text: codeToCopy));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Referral code "$codeToCopy" copied!'),
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: Colors.green.shade700,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: hasCode
              ? Colors.deepPurple.withOpacity(0.1)
              : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'ReferCode : ${hasCode ? codeToCopy : 'No Code'}',
                style: GoogleFonts.poppins(
                  color: hasCode ? Colors.deepPurple : Colors.grey.shade700,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (hasCode) ...[
              const SizedBox(width: 8),
              Icon(
                Icons.copy_all_outlined,
                size: 16,
                color: Colors.deepPurple.withOpacity(0.8),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Builds a stylish card to display user's points and referral count.
  Widget _buildWalletCard() {
    // Read values from the state variables, with default values
    final String referralCountText =
        _isLoadingWallet ? '...' : (_referralCount ?? 0).toString();
    final String totalPointsText =
        _isLoadingWallet ? '...' : (_totalPoints ?? 0).toString();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          colors: [Colors.blue.shade700, Colors.blue.shade900],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Row(
        children: [
          _buildWalletStat(
            // Pass the dynamic text
            value: referralCountText,
            label: 'Total Referrals',
            icon: Icons.group_add_outlined,
          ),
          Container(
            height: 50,
            width: 1.5,
            color: Colors.white24,
            margin: const EdgeInsets.symmetric(horizontal: 16),
          ),
          _buildWalletStat(
            // Pass the dynamic text
            value: totalPointsText,
            label: 'Total Points',
            icon: Icons.star_border_rounded,
          ),
        ],
      ),
    );
  }

  /// Helper for building a single statistic in the wallet card.
  Widget _buildWalletStat({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, color: Colors.white70, size: 28),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Builds a standard section title.
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.poppins(
          fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
    );
  }

  /// Builds the card for Personal Information.
  Widget _buildInfoCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: _InfoRow(
        icon: Icons.phone_outlined,
        title: 'Phone',
        value: appStore.number.validate(value: 'N/A'),
      ),
    );
  }

  /// Builds the list of settings tiles.
  Widget _buildSettingsList() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          _SettingsTile(
            icon: Icons.notifications_outlined,
            title: 'Notifications',
            trailing: Switch(
              value: _notificationsEnabled,
              onChanged: (value) =>
                  setState(() => _notificationsEnabled = value),
              activeColor: Colors.blue,
            ),
          ),
          _SettingsTile(
              icon: Icons.lock_outline_rounded,
              title: 'Change Password',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const ChangePasswordScreen()))),
          _SettingsTile(
              icon: Icons.help_outline_rounded,
              title: 'FAQ',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const FAQScreen()))),
          _SettingsTile(
              icon: Icons.support_agent_rounded,
              title: 'Help & Support',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HelpSupportScreen()))),
          _SettingsTile(
            icon: Icons.rate_review_outlined,
            title: 'Submit a Query / Complaint',
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SubmitQueryScreen())),
          ),
          _SettingsTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Privacy Policy',
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const PrivacyPolicyScreen()))),
          _SettingsTile(
              icon: Icons.info_outline_rounded,
              title: 'About Us',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AboutUsScreen()))),
          _SettingsTile(
            icon: Icons.share_outlined,
            title: 'Share App',
            isLast: true,
            onTap: () {
              Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ShareApp()));
              // Get the referral code from the global appStore
            },
          ),
          _SettingsTile(
            icon: Icons.remove_circle,
            title: 'Delete Account',
            isLast: true,
            onTap: _handleDeleteAccount,
          ),
        ],
      ),
    );
  }

  /// Builds a functional logout button.
  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.logout_rounded),
        label: Text('Log Out', style: GoogleFonts.poppins()),
        onPressed: _handleLogout,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 12),
          foregroundColor: Colors.red.shade700,
          side: BorderSide(color: Colors.red.shade200),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  /// Builds a functional logout button.
  // Widget _buildDeleteAccButton() {
  //   return SizedBox(
  //     width: double.infinity,
  //     child: OutlinedButton.icon(
  //       icon: const Icon(Icons.no_accounts_sharp),
  //       label: Text('Delete Account', style: GoogleFonts.poppins()),
  //       onPressed: _handleDeleteAccount,
  //       style: OutlinedButton.styleFrom(
  //         padding: const EdgeInsets.symmetric(vertical: 12),
  //         foregroundColor: Colors.red.shade700,
  //         side: BorderSide(color: Colors.red.shade200),
  //         shape:
  //             RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  //       ),
  //     ),
  //   );
  // }
}

// --- HELPER WIDGETS ---

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _InfoRow(
      {required this.icon, required this.title, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          Icon(icon, color: Colors.blue, size: 24),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 2),
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final bool isLast;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.isLast = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: isLast
            ? const BorderRadius.only(
                bottomLeft: Radius.circular(12),
                bottomRight: Radius.circular(12))
            : const BorderRadius.only(
                topLeft: Radius.circular(12), topRight: Radius.circular(12)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: isLast
                ? null
                : Border(bottom: BorderSide(color: Colors.grey.shade200)),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.blue, size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Text(title,
                    style: GoogleFonts.poppins(
                        fontSize: 16, fontWeight: FontWeight.w500)),
              ),
              if (trailing != null)
                trailing!
              else if (onTap != null)
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
