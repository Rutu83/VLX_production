// lib/screens/property_request_form_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart'; // <-- 1. IMPORT MOBX
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart'; // <-- 2. IMPORT for appStore
import 'package:vlx_property/network/rest_api.dart'; // <-- 3. IMPORT for createRequest
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class PropertyRequestFormScreen extends StatefulWidget {
  final PropertyType initialType;
  const PropertyRequestFormScreen({super.key, required this.initialType});

  @override
  State<PropertyRequestFormScreen> createState() =>
      _PropertyRequestFormScreenState();
}

class _PropertyRequestFormScreenState extends State<PropertyRequestFormScreen> {
  final _formKey = GlobalKey<FormState>();

  LocationData? _selectedLocation;
  CommercialSubType _commercialType = CommercialSubType.plot;

  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _casteController = TextEditingController();
  final _religionController = TextEditingController();
  final _nationalityController = TextEditingController();
  final _mobileController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // --- 4. PREFILL PERSONAL DETAILS FROM THE STORE ---
    _nameController.text = appStore.name!;
    _mobileController.text = appStore.number!;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _casteController.dispose();
    _religionController.dispose();
    _nationalityController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<LocationData>(
      MaterialPageRoute(builder: (ctx) => const LocationPickerScreen()),
    );
    if (result == null) return;
    setState(() {
      _selectedLocation = result;
    });
  }

  /// --- 5. FULLY IMPLEMENTED SUBMIT FUNCTION ---
  void _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      toast('Please select a desired property location.');
      return;
    }

    appStore.setLoading(true);

    try {
      bool isCommercial = widget.initialType == PropertyType.commercial;

      // --- 6. GATHER ALL DATA INTO A MAP ---
      Map<String, dynamic> data = {
        'request_type': 'property',
        'sub_type': isCommercial ? 'commercial' : 'residential',
        'address': _selectedLocation!.address,
        'latitude': _selectedLocation!.latitude,
        'longitude': _selectedLocation!.longitude,
        'requester_name': _nameController.text.trim(),
        'requester_address': _addressController.text.trim(),
        'requester_caste': _casteController.text.trim(),
        'requester_religion': _religionController.text.trim(),
        'requester_nationality': _nationalityController.text.trim(),
        'requester_mobile': _mobileController.text.trim(),
      };

      // Add commercial-specific data if applicable
      if (isCommercial) {
        data['commercial_subtype'] = _commercialType.name;
      }

      // --- 7. CALL THE API SERVICE ---
      await createRequest(data);

      if (mounted) {
        toast('Request Submitted Successfully!', bgColor: Colors.green);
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
    bool isCommercial = widget.initialType == PropertyType.commercial;
    String title = isCommercial
        ? 'Commercial Property Request'
        : 'Residential Property Request';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(title,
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
      // --- 8. WRAP BODY WITH OBSERVER AND STACK FOR LOADER ---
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
                    _buildSectionTitle('Your Requirements'),
                    _buildLocationPicker('Desired Property Location'),
                    if (isCommercial) ...[
                      const SizedBox(height: 16),
                      _buildCommercialTypeSelector(),
                    ],
                    const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Personal Details'),
                    _buildTextField(
                        _nameController, 'Your Name', Icons.person_outline),
                    _buildTextField(_addressController, 'Your Current Address',
                        Icons.home_work_outlined),
                    _buildTextField(_casteController, 'Caste (Optional)',
                        Icons.group_outlined,
                        isRequired: false),
                    _buildTextField(_religionController, 'Religion (Optional)',
                        Icons.mosque_outlined,
                        isRequired: false),
                    _buildTextField(_nationalityController, 'Nationality',
                        Icons.flag_outlined),
                    _buildTextField(_mobileController, 'Mobile Number',
                        Icons.phone_android_outlined,
                        keyboardType: TextInputType.phone),
                    const Divider(height: 50, thickness: 0.5),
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

  // All helper widgets below this line are unchanged, but I've updated the
  // onPressed handler for the button and added an `isRequired` flag to the text field.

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
        onPressed:
            appStore.isLoading ? null : _submitForm, // Disable when loading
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
                    _selectedLocation?.address ??
                        'Tap to select location from map',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: _selectedLocation == null
                            ? Colors.grey.shade600
                            : Colors.black87)))));
  }

  Widget _buildCommercialTypeSelector() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Type of Commercial Property",
          style:
              GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      Row(children: [
        _buildChoiceChip<CommercialSubType>(
            label: 'Plot',
            value: CommercialSubType.plot,
            groupValue: _commercialType,
            onChanged: (v) => setState(() => _commercialType = v!)),
        _buildChoiceChip<CommercialSubType>(
            label: 'Land',
            value: CommercialSubType.land,
            groupValue: _commercialType,
            onChanged: (v) => setState(() => _commercialType = v!)),
        _buildChoiceChip<CommercialSubType>(
            label: 'House',
            value: CommercialSubType.commercial_house,
            groupValue: _commercialType,
            onChanged: (v) => setState(() => _commercialType = v!))
      ])
    ]);
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {TextInputType keyboardType = TextInputType.text,
      bool isRequired = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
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
              borderSide: const BorderSide(color: Colors.blue, width: 2.0)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.red.shade700, width: 2.0)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.red.shade700, width: 2.0)),
        ),
        validator: (value) {
          if (isRequired && (value == null || value.isEmpty)) {
            return 'This field is required';
          }
          return null;
        },
      ),
    );
  }
}
