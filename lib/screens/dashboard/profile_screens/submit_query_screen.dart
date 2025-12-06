// lib/screens/dashboard/profile_screens/submit_query_screen.dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/utils/colors.dart';

class SubmitQueryScreen extends StatefulWidget {
  const SubmitQueryScreen({super.key});

  @override
  State<SubmitQueryScreen> createState() => _SubmitQueryScreenState();
}

class _SubmitQueryScreenState extends State<SubmitQueryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedQueryType;
  final List<String> _queryTypes = [
    'General Inquiry',
    'Technical Issue',
    'Feedback',
    'Complaint'
  ];

  bool _isLoading = false;

  @override
  void dispose() {
    _subjectController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    // Hide keyboard
    FocusScope.of(context).unfocus();

    // Validate form
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      // In a real app, you would call an API here.
      // For this example, we'll simulate a network call.
      await Future.delayed(const Duration(seconds: 2));

      // Show success message
      toast(
        'Your query has been submitted successfully. We will get back to you shortly.',
        bgColor: Colors.green,
        gravity: ToastGravity.TOP,
        textColor: Colors.white,
      );

      // Navigate back after successful submission
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      log("Error submitting query: $e");
      // Show error message
      toast(
        'Failed to submit query. Please try again later.',
        bgColor: Colors.red,
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: Text(
          'Submit a Query',
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'We are here to help!',
                style: GoogleFonts.poppins(
                    fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Please fill out the form below and we will get back to you as soon as possible.',
                style:
                GoogleFonts.poppins(fontSize: 15, color: Colors.grey[700]),
              ),
              const SizedBox(height: 24),
              // Query Type Dropdown
              DropdownButtonFormField<String>(
                value: _selectedQueryType,
                hint: const Text('Select Query Type'),
                decoration: _inputDecoration(label: 'Query Type'),
                items: _queryTypes.map((String value) {
                  return DropdownMenuItem<String>(
                    value: value,
                    child: Text(value),
                  );
                }).toList(),
                onChanged: (newValue) {
                  setState(() {
                    _selectedQueryType = newValue;
                  });
                },
                validator: (value) =>
                value == null ? 'Please select a query type' : null,
              ),
              const SizedBox(height: 20),

              // Subject Field
              TextFormField(
                controller: _subjectController,
                decoration: _inputDecoration(label: 'Subject'),
                validator: (value) =>
                value!.isEmpty ? 'Please enter a subject' : null,
              ),
              const SizedBox(height: 20),

              // Description Field
              TextFormField(
                controller: _descriptionController,
                decoration: _inputDecoration(label: 'Description'),
                maxLines: 6,
                validator: (value) =>
                value!.isEmpty ? 'Please enter a description' : null,
              ),
              const SizedBox(height: 32),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _handleSubmit,
                  icon: _isLoading
                      ? Container(
                    width: 24,
                    height: 24,
                    padding: const EdgeInsets.all(2.0),
                    child: const CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 3,
                    ),
                  )
                      : const Icon(Icons.send_rounded, size: 20),
                  label: Text(
                    _isLoading ? 'Submitting...' : 'Submit Query',
                    style: GoogleFonts.poppins(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Helper for consistent input decoration
  InputDecoration _inputDecoration({required String label}) {
    return InputDecoration(
      labelText: label,
      alignLabelWithHint: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: primaryColor, width: 2.0),
      ),
    );
  }
}