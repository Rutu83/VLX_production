import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../network/rest_api.dart'; // must expose driverRegister(...)
import '../../ride_dashboard_screen.dart';

class DriverRegistrationScreen extends StatefulWidget {
  const DriverRegistrationScreen({super.key});

  @override
  State<DriverRegistrationScreen> createState() => _DriverRegistrationScreenState();
}

class _DriverRegistrationScreenState extends State<DriverRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _agree = false;
  bool _loading = false;

  // Profile fields (ALL required by controller)
  final TextEditingController _driverNameCtrl = TextEditingController();
  final TextEditingController _mobileCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();
  final TextEditingController _cityCtrl = TextEditingController();
  final TextEditingController _ratePerKmCtrl = TextEditingController();
  final TextEditingController _licenseNoCtrl = TextEditingController();

  // Vehicle (required)
  final TextEditingController _plateNoCtrl = TextEditingController();
  final TextEditingController _makeCtrl = TextEditingController();
  final TextEditingController _modelCtrl = TextEditingController();
  final TextEditingController _colorCtrl = TextEditingController();
  final TextEditingController _capacityCtrl = TextEditingController(); // seats

  // NEW required vehicle fields (match DB & controller)
  String? _vehicleType; // '3' or '4' (required)
  final TextEditingController _vehicleNameCtrl = TextEditingController(); // required
  final TextEditingController _companyCtrl = TextEditingController(); // required

  @override
  void dispose() {
    _driverNameCtrl.dispose();
    _mobileCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _ratePerKmCtrl.dispose();
    _licenseNoCtrl.dispose();

    _plateNoCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _colorCtrl.dispose();
    _capacityCtrl.dispose();

    _vehicleNameCtrl.dispose();
    _companyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppRideColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppRideColors.surface,
        foregroundColor: AppRideColors.onSurface,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Driver Registration",
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF43A047)]),
                borderRadius: BorderRadius.all(Radius.circular(16)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.app_registration_rounded, color: Colors.white, size: 38),
                  const SizedBox(height: 8),
                  Text("Register to Drive",
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text("Provide your details to start taking rides.",
                      style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.9))),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Form(
              key: _formKey,
              child: Column(
                children: [
                  _sectionTitle('Driver (Required)'),
                  _field(
                    controller: _driverNameCtrl,
                    label: "Driver name",
                    icon: Icons.person_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Driver name is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _mobileCtrl,
                    label: "Mobile no",
                    icon: Icons.phone_rounded,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    validator: (v) {
                      final s = (v ?? '').trim();
                      if (s.length != 10) return 'Enter 10-digit mobile number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _addressCtrl,
                    label: "Address",
                    icon: Icons.home_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Address is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _cityCtrl,
                    label: "Location city",
                    icon: Icons.location_city_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'City is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _ratePerKmCtrl,
                    label: "Rate / km (₹)",
                    icon: Icons.currency_rupee_rounded,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                    ],
                    validator: (v) {
                      final d = double.tryParse((v ?? '').trim());
                      if (d == null || d <= 0) return 'Enter a valid rate (> 0)';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _licenseNoCtrl,
                    label: "License number",
                    icon: Icons.badge_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'License number is required' : null,
                  ),

                  const SizedBox(height: 20),
                  _sectionTitle('Vehicle (Required)'),
                  _vehicleTypeDropdown(),
                  const SizedBox(height: 14),
                  _field(
                    controller: _vehicleNameCtrl,
                    label: "Vehicle name",
                    icon: Icons.directions_car_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Vehicle name is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _companyCtrl,
                    label: "Company",
                    icon: Icons.business_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Company is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _plateNoCtrl,
                    label: "Plate number",
                    icon: Icons.confirmation_number_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Plate number is required' : null,
                  ),

                  const SizedBox(height: 14),
                  _field(
                    controller: _colorCtrl,
                    label: "Color",
                    icon: Icons.color_lens_rounded,
                    validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Color is required' : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    controller: _capacityCtrl,
                    label: "Capacity (seats)",
                    icon: Icons.event_seat_rounded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 1) return 'Enter seat capacity';
                      return null;
                    },
                  ),

                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Checkbox(
                        value: _agree,
                        activeColor: AppRideColors.primaryColor,
                        onChanged: (val) => setState(() => _agree = val ?? false),
                      ),
                      Expanded(
                        child: Text(
                          "I confirm that the above details are accurate and agree to the driver terms.",
                          style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _loading ? null : _submitForm,
                      icon: _loading
                          ? const SizedBox(
                          width: 18, height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        _loading ? "Submitting..." : "Complete Registration",
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppRideColors.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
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

  Widget _vehicleTypeDropdown() {
    return DropdownButtonFormField<String>(
      value: _vehicleType,
      items: const [
        DropdownMenuItem(value: '3', child: Text('3 wheel')),
        DropdownMenuItem(value: '4', child: Text('4 wheel')),
      ],
      onChanged: (val) => setState(() => _vehicleType = val),
      decoration: InputDecoration(
        labelText: 'Vehicle type',
        prefixIcon: const Icon(Icons.swap_horiz_rounded, color: AppRideColors.primaryColor),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
      validator: (v) => (v == null || v.isEmpty) ? 'Select vehicle type' : null, // REQUIRED now
    );
  }

  Widget _sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          title.toUpperCase(),
          style: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppRideColors.onSurfaceVariant,
            letterSpacing: 0.8,
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: AppRideColors.primaryColor),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  Future<void> _submitForm() async {
    FocusScope.of(context).unfocus();

    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || !_agree) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please complete all required fields and agree to terms.")),
      );
      return;
    }

    final rate = double.tryParse(_ratePerKmCtrl.text.trim()) ?? 0;
    final capacity = int.tryParse(_capacityCtrl.text.trim()) ?? 0;
    final vehicleType = int.tryParse(_vehicleType ?? '') ?? 0;

    if (rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Rate per km must be greater than 0.")),
      );
      return;
    }
    if (capacity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Capacity must be at least 1 seat.")),
      );
      return;
    }
    if (vehicleType != 3 && vehicleType != 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a valid vehicle type (3 or 4).")),
      );
      return;
    }

    setState(() => _loading = true);
    try {
      // Call helper that matches controller contract
      final resp = await driverRegister(
        // profile
        driverName: _driverNameCtrl.text.trim(),
        mobile: _mobileCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        city: _cityCtrl.text.trim(),
        ratePerKm: rate,
        licenseNo: _licenseNoCtrl.text.trim(),
        // vehicle (NEW required fields included)
        vehicleType: vehicleType,
        vehicleName: _vehicleNameCtrl.text.trim(),
        company: _companyCtrl.text.trim(),
        make: _makeCtrl.text.trim().isEmpty ? null : _makeCtrl.text.trim(),
        model: _modelCtrl.text.trim().isEmpty ? null : _modelCtrl.text.trim(),
        color: _colorCtrl.text.trim().isEmpty ? null : _colorCtrl.text.trim(),
        plateNo: _plateNoCtrl.text.trim(),
        capacity: capacity,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Driver registered successfully!")),
      );
      Navigator.pop(context, true); // Dashboard can refresh on return
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Registration failed: $msg")));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}
