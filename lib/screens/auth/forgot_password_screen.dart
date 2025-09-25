import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';

// If you don't have these colors, you can define them temporarily like this:
const primaryColor = Color(0xFF007BFF); // Example: A nice blue color
const scaffoldSecondaryDark = Color(0xFF1E1E1E); // Example dark color for text

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  // A GlobalKey for the form to handle validation
  final _formKey = GlobalKey<FormState>();

  // A controller to get the text from the email field
  final _emailController = TextEditingController();

  // A state variable to manage the loading indicator on the button
  bool _isLoading = false;

  @override
  void dispose() {
    // It's important to dispose of controllers to free up resources
    _emailController.dispose();
    super.dispose();
  }

  /// --- API LOGIC (PLACEHOLDER) ---
  /// This is where you will call your Laravel API.
  /// We will simulate a network call for now.
  Future<void> _handleForgotPassword() async {
    // First, validate the form. If the email is not valid, it will show an error.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    // Set loading to true to show the progress indicator on the button
    setState(() {
      _isLoading = true;
    });

    try {
      // --- START: API CALL (REPLACE THIS BLOCK) ---
      // This is a placeholder to simulate a 2-second network delay.
      // In the future, you will replace this with your actual API call.
      await Future.delayed(const Duration(seconds: 2));

      // Example of what your real API call might look like:
      // final response = await http.post(
      //   Uri.parse('https://yourapi.com/api/forgot-password'),
      //   headers: {'Content-Type': 'application/json'},
      //   body: jsonEncode({'email': _emailController.text}),
      // );
      //
      // if (response.statusCode == 200) {
      //    // Success
      // } else {
      //    // Failure
      // }
      // --- END: API CALL (REPLACE THIS BLOCK) ---

      // On success, show a confirmation message using the toast from nb_utils
      toast(
        'If an account exists, a reset link has been sent to your email.',
        gravity: ToastGravity.TOP,
        bgColor: Colors.green,
      );

      // Navigate back to the login screen after success
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      // If there's an error (e.g., no internet), show an error message
      toast(
        'Something went wrong. Please try again.',
        gravity: ToastGravity.TOP,
        bgColor: Colors.red,
      );
    } finally {
      // ALWAYS set loading to false in the 'finally' block.
      // This ensures the button becomes active again, even if the API call fails.
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The AppBar provides a back button and a title
      appBar: AppBar(
        title: Text(
          'Forgot Password',
          style: GoogleFonts.roboto(
            fontWeight: FontWeight.bold,
            color: scaffoldSecondaryDark,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: scaffoldSecondaryDark),
          onPressed: () => Navigator.of(context).pop(),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        // Use a Form to enable validation
        child: Form(
          key: _formKey,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Informational Text
                Text(
                  'Enter the email address associated with your account.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.roboto(
                    fontSize: 16.sp,
                    color: Colors.grey[700],
                  ),
                ),
                SizedBox(height: 12.h),
                Text(
                  'We will email you a link to reset your password.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.roboto(
                    fontSize: 14.sp,
                    color: Colors.grey[500],
                  ),
                ),
                SizedBox(height: 40.h),

                // Email Input Field
                // Using AppTextField from nb_utils for a consistent look
                AppTextField(
                  controller: _emailController,
                  textFieldType: TextFieldType.EMAIL,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    hintText: 'you@example.com',
                    prefixIcon: Icon(Icons.email_outlined, size: 20.sp),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12.r),
                      borderSide:
                          const BorderSide(color: primaryColor, width: 2),
                    ),
                  ),
                  // Validator to ensure the email field is not empty and is valid
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email address.';
                    }
                    if (!value.validateEmail()) {
                      return 'Please enter a valid email address.';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 30.h),

                // Submit Button
                // Using AppButton from nb_utils for a consistent look and feel
                AppButton(
                  text: 'Send Reset Link',
                  width: double.infinity, // Makes the button full-width
                  color: primaryColor,
                  textColor: Colors.white,
                  shapeBorder: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.r),
                  ),
                  // The onTap function is disabled if it's currently loading
                  onTap: _isLoading ? null : _handleForgotPassword,
                  // Show a loading indicator or text based on the _isLoading state
                  child: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : Text(
                          'Send Reset Link',
                          style: GoogleFonts.roboto(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
