import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/screens/auth/login.dart';
import 'package:vlx_property/utils/constant.dart';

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

  void _navigateToLogin() async {
    // Use nb_utils to set the flag for consistency
    await setValue(HAS_SEEN_ONBOARDING, true);

    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtil.init(context,
        designSize: const Size(375, 812), minTextAdapt: true);

    return Scaffold(
      // Set the background to white
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // PageView for onboarding content
            Expanded(
              flex: 4,
              child: PageView.builder(
                controller: _pageController,
                itemCount: onboardingData.length,
                onPageChanged: (value) {
                  setState(() {
                    _currentPage = value;
                  });
                },
                itemBuilder: (context, index) => OnboardingPageContent(
                  imagePath: onboardingData[index]['image']!,
                  title: onboardingData[index]['title']!,
                  description: onboardingData[index]['description']!,
                ),
              ),
            ),

            // Bottom navigation section (dots and buttons)
            Expanded(
              flex: 1,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Dot indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        onboardingData.length,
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
                                // Changed to a subtle grey color
                                color: Colors.grey[600],
                                fontSize: 14.sp,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        // Next / Get Started Button
                        ElevatedButton(
                          onPressed: () {
                            if (_currentPage == onboardingData.length - 1) {
                              _navigateToLogin();
                            } else {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeInOut,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            // Changed to your brand's primary blue color
                            backgroundColor: const Color(0xFF1E88E5),
                            // Text color is now white for contrast
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(50.r),
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 30.w, vertical: 14.h),
                          ),
                          child: Text(
                            _currentPage == onboardingData.length - 1
                                ? 'GET STARTED'
                                : 'NEXT',
                            style: TextStyle(
                                fontSize: 14.sp, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper widget to build the dot indicators, now with new colors
  AnimatedContainer buildDot({required int index}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: EdgeInsets.only(right: 5.w),
      height: 8.h,
      width: _currentPage == index ? 24.w : 8.w,
      decoration: BoxDecoration(
        // Changed to your brand's blue for the active dot and grey for inactive
        color:
            _currentPage == index ? const Color(0xFF1E88E5) : Colors.grey[300],
        borderRadius: BorderRadius.circular(5.r),
      ),
    );
  }
}

// Helper widget for the content of each onboarding page, with updated text colors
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
          // Illustration
          Expanded(
            child: Image.asset(
              imagePath,
              fit: BoxFit.contain,
              // Note: If your JPGs have a non-white background, it will show.
              // Transparent PNGs or SVGs are recommended for a seamless look.
            ),
          ),
          SizedBox(height: 30.h),

          // Title
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24.sp,
              fontWeight: FontWeight.bold,
              // Changed to a dark color for readability
              color: const Color(0xFF1A252F),
              height: 1.2,
            ),
          ),
          SizedBox(height: 16.h),

          // Description
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.sp,
              // Changed to a softer grey color
              color: const Color(0xFF64748B),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
