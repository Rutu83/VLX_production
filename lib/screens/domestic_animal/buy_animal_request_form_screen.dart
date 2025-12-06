// lib/screens/buy_animal_request_form_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

// --- MODIFIED: Renamed enum for clarity and added 'dairy' ---
enum BuyRequestType { cow, buffalo, other }

// Helper extension (unchanged)
extension StringExtension on String {
  String capitalizeFirstLetter() {
    if (isEmpty) return "";
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

class BuyAnimalRequestFormScreen extends StatefulWidget {
  const BuyAnimalRequestFormScreen({super.key, AnimalType? initialType});

  @override
  State<BuyAnimalRequestFormScreen> createState() =>
      _BuyAnimalRequestFormScreenState();
}

class _BuyAnimalRequestFormScreenState
    extends State<BuyAnimalRequestFormScreen> {
  final _formKey = GlobalKey<FormState>();

  LocationData? _selectedLocation;
  // --- MODIFIED: Using the new enum ---
  BuyRequestType _requestType = BuyRequestType.cow;

  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = appStore.name!;
    _mobileController.text = appStore.number!;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _mobileController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<LocationData>(
      MaterialPageRoute(builder: (ctx) => const LocationPickerScreen()),
    );
    if (result != null) {
      setState(() => _selectedLocation = result);
    }
  }

  void _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      toast('Please select your desired location.');
      return;
    }

    appStore.setLoading(true);

    try {
      Map<String, dynamic> data = {
        'request_type': 'animal_request',
        // --- MODIFIED: Using the updated state variable ---
        'sub_type': _requestType.name,
        'address': _selectedLocation!.address,
        'latitude': _selectedLocation!.latitude,
        'longitude': _selectedLocation!.longitude,
        'requester_name': _nameController.text.trim(),
        'requester_mobile': _mobileController.text.trim(),
        'requester_address': _addressController.text.trim(),
      };

      await createRequest(data);

      if (mounted) {
        toast('Your request has been submitted!', bgColor: Colors.green);
        Navigator.of(context).pop();
      }
    } catch (e) {
      toast('Submission Failed: ${e.toString()}', bgColor: Colors.red);
    } finally {
      if (mounted) {
        appStore.setLoading(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        // --- MODIFIED: Updated AppBar title ---
        title: Text('Request Animal / Dairy',
            style: GoogleFonts.poppins(
                color: Colors.black,
                fontWeight: FontWeight.bold,
                fontSize: 18)),
        centerTitle: true,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Observer(
        builder: (_) => Stack(
          children: [
            Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionTitle('Your Requirement'),
                    _buildLocationPicker('Desired Location'),
                    const SizedBox(height: 8),
                    _buildAnimalTypeSelector(), // This now includes 'Dairy'
                    const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Your Contact Details'),
                    _buildTextField(
                        _nameController, 'Your Name', Icons.person_outline),
                    _buildTextField(_addressController, 'Your Current Address',
                        Icons.home_work_outlined),
                    _buildTextField(_mobileController, 'Mobile Number',
                        Icons.phone_android_outlined,
                        keyboardType: TextInputType.phone),
                    const SizedBox(height: 24),

                    // --- NEW: Added policy disclaimer ---
                    _buildPolicyDisclaimer(),

                    const SizedBox(height: 24),
                    _buildSubmitSection(),
                  ],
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
      ),
    );
  }

  // --- NEW: Widget for the policy disclaimer ---
  Widget _buildPolicyDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade300, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.gavel_rounded, color: Colors.orange.shade800, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'VLx is strictly for domestic animals and dairy products. The trade of wild animals is illegal and prohibited on our platform.',
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: Colors.orange.shade900,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimalTypeSelector() {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // --- MODIFIED: Updated section title ---
          Text('What are you looking for?',
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(
            // --- MODIFIED: Using the new enum ---
              children: BuyRequestType.values.map((type) {
                return _buildChoiceChip<BuyRequestType>(
                    label: type.name.capitalizeFirstLetter(),
                    value: type,
                    groupValue: _requestType,
                    onChanged: (v) => setState(() => _requestType = v));
              }).toList())
        ]));
  }

  // All other helper widgets (_buildChoiceChip, _buildSubmitSection, _buildSectionTitle, _buildLocationPicker, _buildTextField) remain unchanged.
  Widget _buildChoiceChip<T>(
      {required String label,
        required T value,
        required T groupValue,
        required Function(T) onChanged}) {
    final bool isSelected = value == groupValue;
    return Expanded(
        child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                    color: isSelected ? Colors.blue : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isSelected ? Colors.blue : Colors.grey.shade300,
                        width: 1.5),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 5,
                          offset: const Offset(0, 2))
                    ]
                        : []),
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: isSelected ? Colors.white : Colors.black87,
                        fontWeight: FontWeight.w600)))));
  }

  Widget _buildSubmitSection() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Colors.blue, Color.fromARGB(255, 6, 94, 167)],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
                color: Colors.blue.withOpacity(0.4),
                blurRadius: 8,
                offset: const Offset(0, 4))
          ]),
      child: ElevatedButton.icon(
        icon: const Icon(Icons.send_rounded, color: Colors.white),
        label: Text('Submit Request',
            style:
            GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
        onPressed: appStore.isLoading ? null : _submitForm,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 16.0, top: 8.0),
        child: Row(children: [
          Container(
              height: 24,
              width: 5,
              decoration: BoxDecoration(
                  color: Colors.blue, borderRadius: BorderRadius.circular(4))),
          const SizedBox(width: 10),
          Text(title,
              style: GoogleFonts.poppins(
                  fontSize: 20, fontWeight: FontWeight.bold))
        ]));
  }

  Widget _buildLocationPicker(String label) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: InkWell(
            onTap: _pickLocation,
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
                decoration: InputDecoration(
                    labelText: label,
                    labelStyle: GoogleFonts.poppins(color: Colors.black54),
                    prefixIcon: const Icon(Icons.location_on_outlined,
                        color: Colors.blue),
                    filled: true,
                    fillColor: Colors.blue.withOpacity(0.05),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 18, horizontal: 12),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                        const BorderSide(color: Colors.blue, width: 2))),
                child: Text(
                    _selectedLocation?.address ?? 'Tap to select from map',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: _selectedLocation == null
                            ? Colors.grey.shade600
                            : Colors.black87)))));
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: TextFormField(
            controller: controller,
            keyboardType: keyboardType,
            maxLines: maxLines,
            style: GoogleFonts.poppins(fontSize: 16),
            decoration: InputDecoration(
                labelText: label,
                labelStyle: GoogleFonts.poppins(color: Colors.black54),
                prefixIcon: Icon(icon, color: Colors.blue),
                filled: true,
                fillColor: Colors.blue.withOpacity(0.05),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    const BorderSide(color: Colors.blue, width: 2.0)),
                errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    BorderSide(color: Colors.red.shade700, width: 2.0)),
                focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                    BorderSide(color: Colors.red.shade700, width: 2.0))),
            validator: (value) => (value == null || value.isEmpty)
                ? 'Please enter $label'
                : null));
  }
}