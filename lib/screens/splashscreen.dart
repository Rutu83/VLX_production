import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:vlx_property/main.dart'; // To access the global appStore
import 'package:vlx_property/screens/auth/login.dart';
import 'package:vlx_property/screens/dashboard/dashboard_screen.dart';
import 'package:vlx_property/screens/onboarding/onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  SplashScreenState createState() => SplashScreenState();
}

class SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeInAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _fadeInAnimation =
        CurvedAnimation(parent: _animationController, curve: Curves.easeIn);
    _animationController.forward().then((_) async {
      try {
        await Firebase.initializeApp();
      } catch (e) {
        debugPrint("Firebase Init Error: $e");
      }
      _navigateUser();
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _navigateUser() {
    // The state is already loaded in main.dart, so we can check it instantly.
    if (!mounted) return;

    // We now check the appStore for the onboarding status for consistency.
    if (!appStore.hasSeenOnboarding) {
      // User has NEVER seen onboarding, go there first.
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const OnboardingScreen()),
      );
    } else {
      // Onboarding has been seen, now check login status from the store.
      if (appStore.isLoggedIn) {
        // User is logged in, navigate to Dashboard
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardScreen()),
        );
      } else {
        // User is not logged in, navigate to Login
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // ... your build method remains exactly the same ...
    ScreenUtil.init(context,
        designSize: const Size(360, 690), minTextAdapt: true);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4FC3F7), Color(0xFF1E88E5)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              FadeTransition(
                opacity: _fadeInAnimation,
                child: Image.asset(
                  'assets/logo.png',
                  height: 220.h,
                  width: 220.w,
                  fit: BoxFit.contain,
                ),
              ),
              const Spacer(),
              FadeTransition(
                opacity: _fadeInAnimation,
                child: Text(
                  'Version 1.0.1',
                  style: TextStyle(
                    fontSize: 14.sp,
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              SizedBox(height: 20.h),
            ],
          ),
        ),
      ),
    );
  }
}
