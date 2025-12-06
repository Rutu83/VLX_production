import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/screens/auth/login.dart';
import 'package:vlx_property/utils/constant.dart';

import '../auth/registration.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  // Onboarding content data remains the same
  final List<Map<String, String>> onboardingData = [
    {
      "image": "assets/illustrations/onbord1.jpg",
      "title": "Your Dream Property Awaits",
      "description":
      "Explore thousands of listings for sale or rent, from cozy apartments to spacious commercial properties.",
    },
    {
      "image": "assets/illustrations/onbord2.jpg",
      "title": "Effortless & Smart Search",
      "description":
      "Easily filter by location, price, property type, and amenities to find exactly what you're looking for.",
    },
    {
      "image": "assets/illustrations/onbord3.jpg",
      "title": "Connect Directly, Act Swiftly",
      "description":
      "Contact agents, schedule viewings, and get all the details you need to make your next move.",
    },
  ];

  // --- NAVIGATION METHODS ---
  void _setFlagAndNavigate(Widget destination) async {
    // Set the flag so the user doesn't see onboarding again
    await setValue(HAS_SEEN_ONBOARDING, true);
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => destination),
      );
    }
  }

  void _navigateToLogin() => _setFlagAndNavigate(const LoginScreen());
  void _navigateToRegister() => _setFlagAndNavigate(const RegistrationScreen());

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context,
        designSize: const Size(375, 812), minTextAdapt: true);

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // PageView now includes the original pages + our new GetStartedPage
            Expanded(
              flex: 4,
              child: PageView.builder(
                controller: _pageController,
                // The total item count is the data length + 1 for our new page
                itemCount: onboardingData.length + 1,
                onPageChanged: (value) {
                  setState(() {
                    _currentPage = value;
                  });
                },
                itemBuilder: (context, index) {
                  // If the index is for the last page, show the new GetStartedPage
                  if (index == onboardingData.length) {
                    return GetStartedPage(
                      onLogin: _navigateToLogin,
                      onRegister: _navigateToRegister,
                    );
                  }
                  // Otherwise, show the regular onboarding content
                  return OnboardingPageContent(
                    imagePath: onboardingData[index]['image']!,
                    title: onboardingData[index]['title']!,
                    description: onboardingData[index]['description']!,
                  );
                },
              ),
            ),

            // --- DYNAMIC BOTTOM NAVIGATION SECTION ---
            // This section will gracefully fade out on the last page.
            Expanded(
              flex: 1,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 300),
                // Opacity is 1 (visible) for all pages except the last one
                opacity: _currentPage == onboardingData.length ? 0.0 : 1.0,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Dot indicators
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          // The number of dots should match the number of total pages
                          onboardingData.length + 1,
                              (index) => buildDot(index: index),
                        ),
                      ),
                      SizedBox(height: 50.h),

                      // Navigation Buttons
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Skip Button
                          TextButton(
                            onPressed: _navigateToLogin,
                            child: Text(
                              'SKIP',
                              style: TextStyle(
                                  color: Colors.grey[600],
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          // Next / Get Started Button
                          ElevatedButton(
                            onPressed: () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1E88E5),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(50.r),
                              ),
                              padding: EdgeInsets.symmetric(
                                  horizontal: 30.w, vertical: 14.h),
                            ),
                            child: Text(
                              // The button text changes on the second-to-last page
                              _currentPage == onboardingData.length - 1
                                  ? 'GET STARTED'
                                  : 'NEXT',
                              style: TextStyle(
                                  fontSize: 14.sp,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper widget to build the dot indicators
  AnimatedContainer buildDot({required int index}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: EdgeInsets.only(right: 5.w),
      height: 8.h,
      width: _currentPage == index ? 24.w : 8.w,
      decoration: BoxDecoration(
        color:
        _currentPage == index ? const Color(0xFF1E88E5) : Colors.grey[300],
        borderRadius: BorderRadius.circular(5.r),
      ),
    );
  }
}

// --- NEW WIDGET: The final "Get Started" page ---
// --- NEW WIDGET: The final "Get Started" page ---
// This new version presents two clear, styled choices for the user.
class GetStartedPage extends StatelessWidget {
  final VoidCallback onLogin;
  final VoidCallback onRegister;

  const GetStartedPage({
    super.key,
    required this.onLogin,
    required this.onRegister,
  });

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E88E5);
    const primaryTextColor = Color(0xFF1A252F);
    const secondaryTextColor = Color(0xFF64748B);

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Spacer(flex: 1),
          // A more welcoming and general title for this page
          Text(
            "Join Our Community",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28.sp,
              fontWeight: FontWeight.bold,
              color: primaryTextColor,
            ),
          ),
          SizedBox(height: 12.h),
          Text(
            "Choose how you'd like to proceed to find your next property.",
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              color: secondaryTextColor,
              height: 1.5,
            ),
          ),
          const Spacer(flex: 1),

          // --- Choice Card for New Users (Registration) ---
          _ChoiceCard(
            icon: Icons.person_add_alt_1_rounded,
            title: "New to VLX Property?",
            description: "Create an account to save favorites and connect with agents.",
            buttonText: "CREATE ACCOUNT",
            onPressed: onRegister,
            isPrimary: true, // This will be the filled button
          ),

          SizedBox(height: 24.h),

          // --- Choice Card for Existing Users (Login) ---
          _ChoiceCard(
            icon: Icons.login_rounded,
            title: "Already Have an Account?",
            description: "Log in to access your dashboard and manage properties.",
            buttonText: "LOG IN",
            onPressed: onLogin,
            isPrimary: false, // This will be the outlined button
          ),

          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

// --- HELPER WIDGET: A reusable card for user choices ---
class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onPressed;
  final bool isPrimary;

  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onPressed,
    this.isPrimary = true,
  });

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF1E88E5);
    const primaryTextColor = Color(0xFF1A252F);
    const secondaryTextColor = Color(0xFF64748B);

    return Container(
      padding: EdgeInsets.all(20.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.grey[200]!, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            spreadRadius: 5,
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon and Title Row
          Row(
            children: [
              Icon(icon, color: primaryColor, size: 24.sp),
              SizedBox(width: 12.w),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),

          // Description Text
          Text(
            description,
            style: TextStyle(
              fontSize: 14.sp,
              color: secondaryTextColor,
              height: 1.4,
            ),
          ),
          SizedBox(height: 20.h),

          // Action Button (either filled or outlined)
          SizedBox(
            width: double.infinity,
            child: isPrimary
                ? ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
                elevation: 0,
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
                : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryColor,
                side: const BorderSide(color: primaryColor, width: 1.5),
                padding: EdgeInsets.symmetric(vertical: 14.h),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.r),
                ),
              ),
              child: Text(
                buttonText,
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// This widget remains unchanged.
class OnboardingPageContent extends StatelessWidget {
  final String imagePath, title, description;

  const OnboardingPageContent({
    super.key,
    required this.imagePath,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.w),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Image.asset(
              imagePath,
              fit: BoxFit.contain,
            ),
          ),
          SizedBox(height: 30.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1A252F),
              height: 1.2,
            ),
          ),
          SizedBox(height: 16.h),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              color: const Color(0xFF64748B),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}