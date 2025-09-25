import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vlx_property/main.dart';

// --- THEME COLORS & CONSTANTS FOR VLX ---
const Color kPrimaryColor = Color(0xFF0D47A1); // A deep, professional blue
const Color kAccentColor =
    Color(0xFFFFC107); // A vibrant, contrasting gold/amber
const Color kBackgroundColor = Color(0xFFF4F6FA); // A clean, light background

const String _appPackageName = 'com.vlx.vlx';
const String _appLogoAssetPath = 'assets/logo.jpg';
const String _errorLottiePath = 'assets/animations/error_animation.json';

class ShareApp extends StatefulWidget {
  const ShareApp({super.key});

  @override
  State<ShareApp> createState() => _ShareAppState();
}

class _ShareAppState extends State<ShareApp> {
  // --- STATE VARIABLES ---
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = 'An unexpected error occurred.';

  // This will come from your app's state management (e.g., appStore)
  String _referralCode = '';

  @override
  void initState() {
    super.initState();
    _fetchReferralData();
  }

  // Simulates fetching data like referral code from a server or local store
  Future<void> _fetchReferralData() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      await Future.delayed(const Duration(seconds: 1));
      final code = appStore.refferCode.validate();

      if (!mounted) return;
      setState(() {
        _referralCode = code;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage =
            'Could not load referral data. Please check your connection and try again.';
      });
    }
  }

  // The main sharing logic for your app
  Future<void> _shareReferralLink() async {
    if (_referralCode.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text("Could not generate referral link. Please try again.")),
      );
      return;
    }

    // --- 1. CONSTRUCT THE TEXT AND LINK ---
    const String referralParamKey = 'referral_code';
    final String encodedParams =
        Uri.encodeComponent('$referralParamKey=$_referralCode');

    final String referralLink =
        'https://play.google.com/store/apps/details?id=$_appPackageName&referrer=$encodedParams';

    final String shareText =
        'Discover VLX - The ultimate platform to buy, sell, and rent! 🏡🚗\n\n'
        'I\'m using VLX to find everything from properties and rentals to vehicles and domestic animals. It\'s a great way to connect with the community.\n\n';
    'Sign up using my code to get exclusive benefits!\n\n'
        'My Referral Code: *$_referralCode* 🔑\n\n'
        'Download the app now:\n'
        '$referralLink';

    // --- 2. TRY TO SHARE WITH IMAGE, FALLBACK TO TEXT-ONLY ---
    try {
      final ByteData bytes = await rootBundle.load(_appLogoAssetPath);
      final Uint8List list = bytes.buffer.asUint8List();

      final Directory tempDir = await getTemporaryDirectory();
      final File file = await File('${tempDir.path}/app_logo.png').create();
      await file.writeAsBytes(list);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: shareText,
        subject: 'Join me on VLX!', // <-- UPDATED
      );
    } catch (e) {
      if (kDebugMode) {
        print('Error sharing with image: $e');
      }
      await Share.share(shareText, subject: 'Join me on VLX!'); // <-- UPDATED
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasError) return _buildErrorScreen();

    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: kPrimaryColor))
          : CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                _buildAppBar(),
                _buildHookSection(),
                _buildDetailsSection(),
              ],
            ),
    );
  }

  // --- UI BUILDER METHODS ---

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      backgroundColor: kPrimaryColor,
      pinned: true,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.white),
        onPressed: () => Navigator.of(context).pop(),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.help_outline, color: Colors.white),
          onPressed: () {
            _showReferralInfoDialog(context);
          },
        ),
      ],
    );
  }

  void _showReferralInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          // Modern rounded corners for the dialog
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16.0),
          ),
          // A nice title with an icon
          title: Row(
            children: [
              Icon(
                Icons.star_border_rounded,
                color: Colors.amber.shade700,
              ),
              const SizedBox(width: 10),
              Text(
                'How Points Work',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          // The main content of the dialog
          content: SingleChildScrollView(
            // Prevents overflow on small screens
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Here’s what you need to know about your referral points:",
                  style: GoogleFonts.poppins(fontSize: 14),
                ),
                const SizedBox(height: 16),
                _buildInfoPoint(
                  icon: Icons.group_add_outlined,
                  text:
                      'You earn points for every new user who signs up with your referral code.',
                ),
                const SizedBox(height: 12),
                _buildInfoPoint(
                  icon: Icons.workspace_premium_outlined,
                  text:
                      'These points are your key to unlocking future premium features in our app!',
                ),
                const SizedBox(height: 12),
                _buildInfoPoint(
                  icon: Icons.redeem_rounded,
                  text:
                      'Once our paid version launches, you can redeem your points for subscriptions or exclusive content.',
                ),
                const SizedBox(height: 16),
                Text(
                  "Keep sharing and save up your points!",
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                  ),
                ),
              ],
            ),
          ),
          // The action button to close the dialog
          actions: [
            TextButton(
              child: Text(
                'Got It!',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Colors.blue.shade800,
                ),
              ),
              onPressed: () {
                // Closes the dialog
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  /// Helper widget to build a consistent-looking info point row.
  Widget _buildInfoPoint({required IconData icon, required String text}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.blue.shade600, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.poppins(
                fontSize: 14, color: Colors.black87, height: 1.4),
          ),
        ),
      ],
    );
  }

  SliverToBoxAdapter _buildHookSection() {
    return SliverToBoxAdapter(
      child: Container(
        padding: EdgeInsets.only(bottom: 40.h),
        decoration: const BoxDecoration(
          color: kPrimaryColor,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 32.w),
          child: Column(
            children: [
              SizedBox(height: 10.h),
              Text(
                'Refer & Earn!',
                style: GoogleFonts.poppins(
                  fontSize: 40.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 16.h),
              Text(
                'Invite friends to VLX & earn\n10 points for every successful referral.', // <-- UPDATED
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w400,
                  color: Colors.white.withOpacity(0.9),
                  height: 1.5,
                ),
              ),
              SizedBox(height: 40.h),
              ElevatedButton.icon(
                icon: const Icon(Icons.share_rounded),
                onPressed: _shareReferralLink,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kAccentColor,
                  foregroundColor: Colors.black87,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(50.r),
                  ),
                  padding:
                      EdgeInsets.symmetric(vertical: 14.h, horizontal: 40.w),
                ),
                label: Text(
                  'Share Your Link',
                  style: GoogleFonts.poppins(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              _buildReferralCodeSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReferralCodeSection() {
    if (_referralCode.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: EdgeInsets.only(top: 24.h),
      child: Column(
        children: [
          Text(
            "Or share your code directly",
            style: GoogleFonts.poppins(
              fontSize: 14.sp,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            padding:
                EdgeInsets.only(left: 24.w, right: 12.w, top: 8.h, bottom: 8.h),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.15),
              borderRadius: BorderRadius.circular(50.r),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _referralCode,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: kAccentColor,
                    letterSpacing: 2.5,
                  ),
                ),
                SizedBox(width: 8.w),
                IconButton(
                  icon: const Icon(Icons.copy_all_rounded, color: Colors.white),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: _referralCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content:
                            const Text('Referral code copied to clipboard!'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: kPrimaryColor,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r)),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  SliverToBoxAdapter _buildDetailsSection() {
    return SliverToBoxAdapter(
      child: Container(
        transform: Matrix4.translationValues(0.0, -20.0, 0.0),
        decoration: BoxDecoration(
          color: kBackgroundColor,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30.r)),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "How It Works",
                style: GoogleFonts.poppins(
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(height: 20.h),
              _buildHowItWorksStep(
                icon: Icons.mail_lock_rounded,
                title: 'Share Your Link',
                subtitle:
                    'Send your unique referral link or code to your friends.',
                iconColor: Colors.blue.shade700,
              ),
              _buildHowItWorksStep(
                icon: Icons.person_add_alt_1_rounded,
                title: 'Friend Signs Up',
                subtitle:
                    'Your friend downloads the app and registers using your code.',
                iconColor: Colors.green.shade600,
              ),
              _buildHowItWorksStep(
                icon: Icons.star_border_purple500_rounded,
                title: 'You Earn Points!',
                subtitle:
                    'You receive 10 points in your wallet for the successful referral.',
                iconColor: kAccentColor,
              ),
              SizedBox(height: 24.h),
              _buildPointsUsageNote(), // <-- NEWLY ADDED WIDGET
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHowItWorksStep({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color iconColor,
  }) {
    return Card(
      margin: EdgeInsets.only(bottom: 16.h),
      elevation: 2,
      shadowColor: Colors.grey.withOpacity(0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h, horizontal: 12.w),
        child: Row(
          children: [
            CircleAvatar(
              radius: 24.r,
              backgroundColor: iconColor.withOpacity(0.15),
              child: Icon(
                icon,
                color: iconColor,
                size: 26.sp,
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 13.sp,
                      color: Colors.black54,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- NEW WIDGET FOR THE POINTS USAGE NOTE ---
  Widget _buildPointsUsageNote() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: kPrimaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12.r),
        border: Border.all(
          color: kPrimaryColor.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: kPrimaryColor,
            size: 22.sp,
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Text(
              "Note: These points can be redeemed for exciting paid features that we will be launching in the future!",
              style: GoogleFonts.poppins(
                fontSize: 13.sp,
                color: kPrimaryColor.withOpacity(0.9),
                height: 1.4,
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Scaffold(
      backgroundColor: kBackgroundColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Lottie.asset(_errorLottiePath, width: 250, height: 250),
              const SizedBox(height: 20),
              Text('Oops! Something Went Wrong',
                  style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87)),
              const SizedBox(height: 10),
              Text(_errorMessage,
                  style: GoogleFonts.poppins(
                      fontSize: 16, color: Colors.grey.shade700),
                  textAlign: TextAlign.center),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _fetchReferralData,
                icon: const Icon(Icons.refresh, color: Colors.white),
                label: const Text("Retry",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
