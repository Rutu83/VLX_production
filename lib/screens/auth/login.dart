// import 'package:firebase_messaging/firebase_messaging.dart'; // Commented out - Firebase not configured
import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart'; // <-- 1. IMPORT FLUTTER_MOBX (Fixes 'Observer' error)
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart'; // <-- 2. IMPORT main.dart to get the global appStore
import 'package:vlx_property/network/rest_api.dart'; // <-- 3. IMPORT your API file (Fixes 'saveUserData' error)
import 'package:vlx_property/screens/auth/forgot_password_screen.dart';
import 'package:vlx_property/screens/auth/registration.dart';
import 'package:vlx_property/screens/dashboard/dashboard_screen.dart';
import 'package:vlx_property/screens/auth/phone_login_screen.dart'; // Import Phone Login
// Note: You no longer need to import 'package:vlx_property/store/app_store.dart' here
// because the global `appStore` instance is now imported from `main.dart`.

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isPasswordVisible = false;

  // String? _fcmToken; // Commented out - Firebase not configured
  // bool _isFetchingToken = true; // Commented out - Firebase not configured

  @override
  void initState() {
    super.initState();
    // --- FCM token fetching commented out - Firebase not configured ---
    // _getAndSetFcmToken();
  }

  // --- FCM token function commented out - Firebase not configured ---
  // Future<void> _getAndSetFcmToken() async {
  //   try {
  //     String? token = null; // Pass null since Firebase is not configured
  //     log("🔔🔔🔔 FCM Token set to null (Firebase not configured): $token 🔔🔔🔔");
  //     if (mounted) {
  //       setState(() {
  //         _fcmToken = token;
  //         _isFetchingToken = false; // Token has been set
  //       });
  //     }
  //   } catch (e) {
  //     log("Error setting FCM token on Login Screen: $e");
  //     if (mounted) {
  //       setState(() {
  //         _isFetchingToken = false; // Stop trying to fetch
  //       });
  //     }
  //   }
  // }

  @override
  void dispose() {
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState!.validate()) {
      // FCM token validation commented out - Firebase not configured
      appStore.setLoading(true);

      Map<String, dynamic> request = {
        'login': _loginController.text.trim(),
        'password': _passwordController.text,
        // 'fcm_token': _fcmToken, // Commented out - Firebase not configured
      };

      try {
        // --- FIX: PASS THE CORRECT ENDPOINT TO THE API FUNCTION ---
        final loginResponse = await loginUser(request);

        // This function saves data to both AppStore and SharedPreferences
        await saveUserData(loginResponse);

        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => const DashboardScreen()),
            (Route<dynamic> route) => false,
          );
        }
      } catch (e) {
        if (mounted) {
          toast(
            'Error: ${e.toString().replaceAll("Exception: ", "")}',
            bgColor: Colors.redAccent,
            textColor: Colors.white,
          );
        }
      } finally {
        if (mounted) {
          appStore.setLoading(false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // 4. WRAP THE ENTIRE WIDGET'S UI WITH THE OBSERVER WIDGET
    // `Observer` is now found because we imported flutter_mobx.
    return Observer(
      builder: (_) {
        return Scaffold(
          body: Stack(
            children: [
              // YOUR UI REMAINS IDENTICAL
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF4FC3F7), Color(0xFF1E88E5)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Center(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 24.w),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Image.asset(
                            'assets/logo.png',
                            height: 120.h,
                            width: 120.w,
                          ),
                          SizedBox(height: 16.h),
                          Text(
                            'Welcome Back!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 26.sp,
                                fontWeight: FontWeight.bold),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            'Log in to your account',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: Colors.white70, fontSize: 16.sp),
                          ),
                          SizedBox(height: 40.h),
                          TextFormField(
                            controller: _loginController,
                            keyboardType: TextInputType.text,
                            style: const TextStyle(color: Colors.white),
                            decoration: buildInputDecoration(
                                'Email or Mobile', Icons.person_outline),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Please enter your email or mobile number';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 20.h),
                          TextFormField(
                            controller: _passwordController,
                            obscureText: !_isPasswordVisible,
                            style: const TextStyle(color: Colors.white),
                            decoration: buildInputDecoration(
                                    'Password', Icons.lock_outline)
                                .copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(
                                    _isPasswordVisible
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: Colors.white70),
                                onPressed: () => setState(() =>
                                    _isPasswordVisible = !_isPasswordVisible),
                              ),
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please enter your password';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 10.h),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (context) =>
                                          const ForgotPasswordScreen()),
                                );
                              },
                              child: Text(
                                'Forgot Password?',
                                style: TextStyle(
                                    color: Colors.white, fontSize: 14.sp),
                              ),
                            ),
                          ),
                          SizedBox(height: 20.h),
                          ElevatedButton(
                            // Read the state directly from the global store
                            onPressed: appStore.isLoading ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 16.h),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.r)),
                            ),
                            child: appStore.isLoading
                                ? const CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(0xFF1E88E5)),
                                  )
                                : Text(
                                    'LOGIN',
                                    style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1E88E5)),
                                  ),
                          ),
                          SizedBox(height: 24.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("Don't have an account? ",
                                  style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w600)),
                              GestureDetector(
                                onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (context) =>
                                            const RegistrationScreen())),
                                child: Text('Register Now',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18.sp)),
                              ),
                            ],
                          ),
                          SizedBox(height: 24.h),
                          // TEMPORARY: Button to test New Phone Login
                          OutlinedButton(
                            onPressed: () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: Colors.white70),
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.r),
                              ),
                            ),
                            child: Text(
                              'Try New Phone Login 📱',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14.sp,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (appStore.isLoading)
                Container(
                  color: Colors.black.withOpacity(0.5),
                  child: const Center(
                      child: CircularProgressIndicator(color: Colors.white)),
                ),
            ],
          ),
        );
      },
    );
  }

  InputDecoration buildInputDecoration(String label, IconData prefixIcon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      prefixIcon: Icon(prefixIcon, color: Colors.white70),
      filled: true,
      fillColor: Colors.white.withOpacity(0.1),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.5)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Colors.white),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12.r),
        borderSide: const BorderSide(color: Colors.redAccent, width: 2),
      ),
    );
  }
}
