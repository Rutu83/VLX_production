import 'dart:convert'; // --- NEW ---

// import 'package:firebase_messaging/firebase_messaging.dart'; // Commented out - Firebase not configured
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:http/http.dart' as http; // --- NEW ---
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/screens/auth/login.dart';
import 'package:vlx_property/screens/dashboard/dashboard_screen.dart';
import 'package:vlx_property/screens/dashboard/profile_screens/privacy_policy_screen.dart';
// import 'package:vlx_property/utils/notification_service.dart'; // Commented out - may depend on Firebase
import 'package:vlx_property/utils/referral_service.dart'; // --- NEW ---

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _referralCodeController = TextEditingController(); // --- NEW ---

  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;
  bool _isPrivacyPolicyAccepted = false;

  // --- NEW: Referral Logic State ---
  bool _isVerifyingReferral = false;
  String? _verifiedReferrerId;
  String? _verifiedReferrerUsername;

  @override
  void initState() {
    super.initState();
    // --- NEW: Initialize referral system ---
    _initializeReferralCode();

    // --- NEW: Add listener to verify code on input ---
    _referralCodeController.addListener(() {
      final code = _referralCodeController.text.trim();
      // Trigger verification when code is of a certain length
      if (code.length >= 5 && !_isVerifyingReferral) {
        _verifyReferralCode(code);
      } else {
        // Clear verification if user deletes the code
        setState(() {
          _verifiedReferrerId = null;
          _verifiedReferrerUsername = null;
        });
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _referralCodeController.dispose(); // --- NEW ---
    super.dispose();
  }

  // --- NEW: Method to auto-fill referral code ---
  Future<void> _initializeReferralCode() async {
    await Future.delayed(const Duration(milliseconds: 500)); // Wait for UI
    if (!mounted) return;

    // 1. Check for install referrer first
    String? installReferrerCode =
        await ReferralService.getInstallReferrerCode();
    if (installReferrerCode != null && installReferrerCode.isNotEmpty) {
      _referralCodeController.text = installReferrerCode;
      await _verifyReferralCode(installReferrerCode);
      return;
    }

    // 2. If no install referrer, check clipboard
    String? clipboardCode =
        await ReferralService.checkClipboardForReferralCode();
    if (clipboardCode != null && clipboardCode.isNotEmpty) {
      _referralCodeController.text = clipboardCode;
      await _verifyReferralCode(clipboardCode);
    }
  }

  // --- NEW: Method to verify the code against your API ---
  Future<void> _verifyReferralCode(String code) async {
    if (code.trim().isEmpty) return;

    setState(() {
      _isVerifyingReferral = true;
      _verifiedReferrerId = null; // Reset previous verification
    });

    // NOTE: Update 'YOUR_BASE_URL' and the endpoint '/search-user' to match your API
    const String baseUrl = "https://your-api-base-url.com/api/";
    final uri = Uri.parse('${baseUrl}search-user-by-referral?code=$code');

    try {
      final response = await http.get(uri);
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        // Assuming your API returns a user object on success
        if (data != null && data['user'] != null) {
          final user = data['user'];
          setState(() {
            _verifiedReferrerId = user['id'].toString();
            _verifiedReferrerUsername = user['name'].toString();
          });
          toast('Referral from "$_verifiedReferrerUsername" applied!',
              bgColor: Colors.green);
        } else {
          // API returned 200 but no user found
          toast('Invalid referral code.', bgColor: Colors.orange);
        }
      } else {
        // Handle API errors (e.g., 404 Not Found)
        toast('Invalid referral code.', bgColor: Colors.orange);
      }
    } catch (e) {
      log('Error verifying referral code: $e');
      if (mounted) toast('Network error verifying code.', bgColor: Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isVerifyingReferral = false);
      }
    }
  }

  /// --- API CALLING LOGIC (UPDATED) ---
  void _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (_formKey.currentState!.validate()) {
      appStore.setLoading(true);

      try {
        // String? fcmToken = null; // Commented out - Firebase not configured

        // log("FCM Token: $fcmToken (null - Firebase not configured)");
        print('refer code : ${_referralCodeController.text.trim()}');
        Map<String, dynamic> request = {
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'mobile_no': _mobileController.text.trim(),
          'password': _passwordController.text,
          'password_confirmation': _confirmPasswordController.text,
          // 'fcm_token': fcmToken, // Commented out - Firebase not configured
          'perent_code': _referralCodeController.text.trim(),
        };

        // --- NEW: Add referrer_id to the request if it's verified ---
        if (_verifiedReferrerId != null) {
          request['referrer_id'] = _verifiedReferrerId;
        }

        final registrationResponse = await registerUser(request);
        await saveUserData(registrationResponse);
        // await NotificationService().showWelcomeNotification(); // Commented out - may depend on Firebase

        if (mounted) {
          toast('Registration Successful!', bgColor: Colors.green);
          const DashboardScreen().launch(context, isNewTask: true);
        }
      } catch (e) {
        log('--- UI Error ---');
        log('Error caught in RegistrationScreen: $e');
        log('--- End UI Error ---');
        if (mounted) {
          toast('Error: ${e.toString().replaceAll("Exception: ", "")}',
              bgColor: Colors.redAccent);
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
    return Observer(
      builder: (_) {
        return Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: Stack(
            children: [
              Container(
                width: double.infinity,
                height: double.infinity,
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
                          SizedBox(height: 60.h),
                          Text('Create Account',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 26.sp,
                                  fontWeight: FontWeight.bold)),
                          SizedBox(height: 8.h),
                          Text('Start your journey with us',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 16.sp)),
                          SizedBox(height: 40.h),

                          // --- ALL TEXT FIELDS FROM HERE ARE THE SAME ---
                          TextFormField(
                              controller: _nameController,
                              style: const TextStyle(color: Colors.white),
                              decoration: buildInputDecoration(
                                  'Full Name', Icons.person_outline),
                              validator: (v) => v!.trim().isEmpty
                                  ? 'Please enter your name'
                                  : null),
                          SizedBox(height: 20.h),
                          TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              style: const TextStyle(color: Colors.white),
                              decoration: buildInputDecoration(
                                  'Email Address (Optional)',
                                  Icons.email_outlined),
                              validator: (v) {
                                if (v != null &&
                                    v.isNotEmpty &&
                                    !v.validateEmail()) {
                                  return 'Please enter a valid email';
                                }
                                return null;
                              }),
                          SizedBox(height: 20.h),
                          TextFormField(
                              controller: _mobileController,
                              keyboardType: TextInputType.phone,
                              style: const TextStyle(color: Colors.white),
                              decoration: buildInputDecoration(
                                  'Mobile Number (Optional)',
                                  Icons.phone_outlined),
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                              validator: (v) {
                                if (v != null &&
                                    v.isNotEmpty &&
                                    v.length < 10) {
                                  return 'Please enter a valid mobile number';
                                }
                                return null;
                              }),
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
                                            _isPasswordVisible =
                                                !_isPasswordVisible)),
                                    // --- ADD THESE LINES FOR THE NOTE ---
                                    helperText:
                                        'Password must be at least 6 characters',
                                    helperStyle: const TextStyle(
                                        color: Colors
                                            .white70) // Optional: style the text
                                    // --- END OF ADDED LINES ---
                                    ),
                            validator: (v) {
                              if (v == null || v.isEmpty) {
                                return 'Please enter a password';
                              }
                              if (v.length < 6) {
                                // The validator message will now only show if they fail
                                // to meet the requirement.
                                return 'Password must be at least 6 characters';
                              }
                              return null;
                            },
                          ),
                          SizedBox(height: 20.h),
                          TextFormField(
                              controller: _confirmPasswordController,
                              obscureText: !_isConfirmPasswordVisible,
                              style: const TextStyle(color: Colors.white),
                              decoration: buildInputDecoration(
                                      'Confirm Password', Icons.lock_outline)
                                  .copyWith(
                                      suffixIcon: IconButton(
                                          icon: Icon(
                                              _isConfirmPasswordVisible
                                                  ? Icons
                                                      .visibility_off_outlined
                                                  : Icons.visibility_outlined,
                                              color: Colors.white70),
                                          onPressed: () => setState(() =>
                                              _isConfirmPasswordVisible =
                                                  !_isConfirmPasswordVisible))),
                              validator: (v) => v != _passwordController.text
                                  ? 'Passwords do not match'
                                  : null),
                          SizedBox(height: 20.h),

                          // --- NEW: Referral Code Field ---
                          TextFormField(
                            controller: _referralCodeController,
                            style: const TextStyle(color: Colors.white),
                            decoration: buildInputDecoration(
                                    'Referral Code (Optional)',
                                    Icons.group_add_outlined)
                                .copyWith(
                              suffixIcon: _isVerifyingReferral
                                  ? const Padding(
                                      padding: EdgeInsets.all(12.0),
                                      child: SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white)),
                                    )
                                  : _verifiedReferrerId != null
                                      ? const Icon(Icons.check_circle_outline,
                                          color: Colors.lightGreenAccent)
                                      : null,
                            ),
                          ),
                          SizedBox(height: 25.h),

                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Checkbox(
                                  value: _isPrivacyPolicyAccepted,
                                  onChanged: (v) => setState(
                                      () => _isPrivacyPolicyAccepted = v!),
                                  checkColor: const Color(0xFF1E88E5),
                                  activeColor: Colors.white,
                                  side:
                                      const BorderSide(color: Colors.white70)),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 13.sp),
                                    children: [
                                      const TextSpan(
                                          text:
                                              'I have read and agree to the '),
                                      TextSpan(
                                          text: 'Privacy Policy',
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              decoration:
                                                  TextDecoration.underline),
                                          recognizer: TapGestureRecognizer()
                                            ..onTap = () =>
                                                const PrivacyPolicyScreen()
                                                    .launch(context)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: 5.h),
                          ElevatedButton(
                            onPressed: (appStore.isLoading ||
                                    !_isPrivacyPolicyAccepted)
                                ? null
                                : _handleRegister,
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                disabledBackgroundColor:
                                    Colors.white.withOpacity(0.5),
                                padding: EdgeInsets.symmetric(vertical: 16.h),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12.r))),
                            child: appStore.isLoading
                                ? const CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(0xFF1E88E5)))
                                : Text('REGISTER',
                                    style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF1E88E5))),
                          ),
                          SizedBox(height: 5.h),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text("Already Have an Account? ",
                                  style: TextStyle(
                                      color: Colors.white70, fontSize: 14.sp)),
                              GestureDetector(
                                  onTap: () =>
                                      const LoginScreen().launch(context),
                                  child: Text('Login',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14.sp))),
                            ],
                          ),
                          SizedBox(height: 24.h),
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
                        child: CircularProgressIndicator(color: Colors.white))),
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
          borderSide: BorderSide(color: Colors.white.withOpacity(0.5))),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Colors.white)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Colors.redAccent)),
      focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.r),
          borderSide: const BorderSide(color: Colors.redAccent, width: 2)),
    );
  }
}
