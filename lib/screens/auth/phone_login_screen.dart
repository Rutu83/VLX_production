import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart'; // Import ScreenUtil
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vlx_property/screens/auth/login.dart';
import 'package:vlx_property/screens/auth/otp_verification_screen.dart';

class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({Key? key}) : super(key: key);

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  
  bool _isLoading = false;
  bool _isCheckingUser = false;
  
  String _selectedCountryCode = '+91';
  final List<String> _countryCodes = [
    '+93', '+355', '+213', '+1684', '+376', '+244', '+1264', '+672', '+1268', '+54', '+374', '+297', '+61', '+43', '+994', '+1242', '+973', '+880', '+1246', '+375', '+32', '+501', '+229', '+1441', '+975', '+591', '+387', '+267', '+55', '+246', '+1284', '+673', '+359', '+226', '+257', '+855', '+237', '+1', '+238', '+1345', '+236', '+235', '+56', '+86', '+61', '+61', '+57', '+269', '+242', '+243', '+682', '+506', '+385', '+53', '+599', '+357', '+420', '+45', '+253', '+1767', '+1809', '+1829', '+1849', '+670', '+593', '+20', '+503', '+240', '+291', '+372', '+251', '+500', '+298', '+679', '+358', '+33', '+594', '+689', '+241', '+220', '+995', '+49', '+233', '+350', '+30', '+299', '+1473', '+590', '+1671', '+502', '+224', '+245', '+592', '+509', '+504', '+852', '+36', '+354', '+91', '+62', '+98', '+964', '+353', '+972', '+39', '+225', '+1876', '+81', '+962', '+7', '+254', '+686', '+383', '+965', '+996', '+856', '+371', '+961', '+266', '+231', '+218', '+423', '+370', '+352', '+853', '+389', '+261', '+265', '+60', '+960', '+223', '+356', '+692', '+596', '+222', '+230', '+262', '+52', '+691', '+373', '+377', '+976', '+382', '+1664', '+212', '+258', '+95', '+264', '+674', '+977', '+31', '+599', '+687', '+64', '+505', '+227', '+234', '+683', '+672', '+850', '+1670', '+47', '+968', '+92', '+680', '+970', '+507', '+675', '+595', '+51', '+63', '+64', '+48', '+351', '+1787', '+1939', '+974', '+262', '+40', '+7', '+250', '+290', '+1869', '+1758', '+590', '+508', '+1784', '+685', '+378', '+239', '+966', '+221', '+381', '+248', '+232', '+65', '+421', '+386', '+677', '+252', '+27', '+82', '+211', '+34', '+94', '+249', '+597', '+47', '+268', '+46', '+41', '+963', '+886', '+992', '+255', '+66', '+228', '+690', '+676', '+1868', '+216', '+90', '+993', '+1649', '+688', '+1340', '+256', '+380', '+971', '+44', '+1', '+598', '+998', '+678', '+58', '+84', '+681', '+212', '+967', '+260', '+263'
  ];
  
  // User status tracking
  String _userStatus = ''; // 'new', 'existing', or ''
  String _existingUserName = '';
  
  // Animation
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  // --- LOGIC: Check User Status in Firestore ---
  Future<void> _checkUserExists() async {
    final rawNumber = _phoneController.text.trim();
    if (rawNumber.length < 8) return;

    final phoneNumber = '$_selectedCountryCode$rawNumber';
    
    setState(() {
      _isCheckingUser = true;
      _userStatus = '';
      _existingUserName = '';
    });

    try {
      final QuerySnapshot query = await FirebaseFirestore.instance
          .collection('users')
          .where('phoneNumber', isEqualTo: phoneNumber)
          .limit(1)
          .get();

      if (mounted) {
        if (query.docs.isNotEmpty) {
          final userData = query.docs.first.data() as Map<String, dynamic>;
          setState(() {
            _userStatus = 'existing';
            _existingUserName = userData['name'] ?? userData['displayName'] ?? 'User';
          });
        } else {
          setState(() {
            _userStatus = 'new';
          });
        }
      }
    } catch (e) {
      debugPrint('Error checking user: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCheckingUser = false;
        });
      }
    }
  }

  // --- LOGIC: Firebase Phone Auth ---
  Future<void> _verifyPhoneNumber() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final phoneNumber = '$_selectedCountryCode${_phoneController.text.trim()}';

    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-resolution (Android mostly)
          debugPrint('✅ Auto-verification completed');
          await FirebaseAuth.instance.signInWithCredential(credential);
          if (mounted) {
             // Navigate to home logic is usually handled by auth state listener, 
             // but we will let OTP screen handle logical next steps if we want consistency,
             // or just go straight to dashboard. 
             // For now, let's stop loading and maybe show success. 
             // Ideally we want to pass this credential to the next screen or sign in here.
             // If we check requirements, usually OTP screen handles the "Account Created" messaging.
             // But if specific auto-verify happens, we can skip UI.
             // Let's just sign in and let the app stream listener handle it, OR notify user.
          }
          setState(() => _isLoading = false);
        },
        verificationFailed: (FirebaseAuthException e) {
          debugPrint('❌ Verification Failed: ${e.message}');
          setState(() => _isLoading = false);
          _showSnackBar('Verification failed: ${e.message}', isError: true);
        },
        codeSent: (String verificationId, int? resendToken) {
          debugPrint('📨 Code Sent: $verificationId');
          setState(() => _isLoading = false);
          
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => OTPVerificationScreen(
                phoneNumber: phoneNumber,
                verificationId: verificationId,
                isExistingUser: _userStatus == 'existing',
                existingUserName: _existingUserName,
              ),
            ),
          );
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          debugPrint('⏰ Auto-retrieval timeout: $verificationId');
          // We can store this ID if needed to manually verify later
          if (mounted) {
             setState(() => _isLoading = false);
          }
        },
      );
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar('Error sending OTP: $e', isError: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // --- UI: Components ---

  @override
  Widget build(BuildContext context) {
    // Premium Gradient
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF4FC3F7), Color(0xFF1E88E5)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // --- Header Image/Icon ---
                    Image.asset(
                      'assets/logo.png',
                      height: 120.h,
                      width: 120.w,
                    ),
                    const SizedBox(height: 30),

                    // --- Glass Card ---
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                        child: Container(
                          padding: const EdgeInsets.all(32),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: Colors.white.withOpacity(0.2), width: 1.5),
                          ),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  _userStatus == 'existing' 
                                      ? 'Welcome Back${_existingUserName.isNotEmpty ? ", $_existingUserName" : ""}!'
                                      : 'Get Started',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Enter your mobile number to continue',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withOpacity(0.8),
                                  ),
                                ),
                                const SizedBox(height: 32),

                                // --- Phone Input ---
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      // Country Code Dropdown
                                      DropdownButtonHideUnderline(
                                        child: DropdownButton<String>(
                                          value: _selectedCountryCode,
                                          dropdownColor: const Color(0xFF2E3192),
                                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white70),
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                          ),
                                          onChanged: (val) {
                                            if (val != null) setState(() => _selectedCountryCode = val);
                                          },
                                          items: _countryCodes.map((code) => DropdownMenuItem(
                                            value: code,
                                            child: Text(code),
                                          )).toList(),
                                        ),
                                      ),
                                      Container(
                                        margin: const EdgeInsets.symmetric(horizontal: 12),
                                        height: 24,
                                        width: 1,
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                      // Text Field
                                      Expanded(
                                        child: TextFormField(
                                          controller: _phoneController,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 1.2,
                                          ),
                                          keyboardType: TextInputType.phone,
                                          inputFormatters: [
                                            FilteringTextInputFormatter.digitsOnly,
                                            LengthLimitingTextInputFormatter(10),
                                          ],
                                          decoration: InputDecoration(
                                            hintText: 'Phone Number',
                                            hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                                            border: InputBorder.none,
                                          ),
                                          onChanged: (val) {
                                            if (val.length == 10) _checkUserExists();
                                          },
                                          validator: (val) {
                                            if (val == null || val.length < 10) return 'Invalid phone number';
                                            return null;
                                          },
                                        ),
                                      ),
                                      if (_isCheckingUser)
                                        const SizedBox(
                                          height: 16, width: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                        )
                                      else if (_userStatus.isNotEmpty)
                                        Icon(
                                          _userStatus == 'existing' ? Icons.check_circle : Icons.person_add,
                                          color: Colors.lightGreenAccent,
                                          size: 20,
                                        ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 24),

                                // --- Continue Button ---
                                ElevatedButton(
                                  onPressed: _isLoading ? null : _verifyPhoneNumber,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: const Color(0xFF2E3192),
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 8,
                                    shadowColor: Colors.black.withOpacity(0.3),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 24, width: 24,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2E3192)),
                                        )
                                      : const Text(
                                          'CONTINUE',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 1.0,
                                          ),
                                        ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // --- OR Divider ---
                    Row(
                      children: [
                        Expanded(child: Divider(color: Colors.white.withOpacity(0.3))),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Text(
                            'OR',
                            style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12),
                          ),
                        ),
                        Expanded(child: Divider(color: Colors.white.withOpacity(0.3))),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // --- Email Login Button ---
                    TextButton(
                      onPressed: () {
                         Navigator.pushReplacement(
                           context, 
                           MaterialPageRoute(builder: (_) => const LoginScreen())
                         );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                        backgroundColor: Colors.white.withOpacity(0.1),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                          side: BorderSide(color: Colors.white.withOpacity(0.3)),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.email_outlined, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'Login with Email',
                            style: TextStyle(
                              color: Colors.white, 
                              fontWeight: FontWeight.w600
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 48),
                    
                    // --- Footer ---
                    Text(
                      'By continuing, you agree to our Terms & Privacy Policy',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.5),
                        fontSize: 10,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
 