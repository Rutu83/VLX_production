// lib/screens/vehicle/add_vehicle_request_form_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart'; // <-- 1. IMPORT MOBX
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart'; // <-- 2. IMPORT for appStore
import 'package:vlx_property/network/rest_api.dart'; // <-- 3. IMPORT for createRequest
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class AddVehicleRequestFormScreen extends StatefulWidget {
  final VehicleType initialType;
  const AddVehicleRequestFormScreen({super.key, required this.initialType});

  @override
  State<AddVehicleRequestFormScreen> createState() =>
      _AddVehicleRequestFormScreenState();
}

class _AddVehicleRequestFormScreenState
    extends State<AddVehicleRequestFormScreen> {
  final _formKey = GlobalKey<FormState>();

  LocationData? _selectedLocation;

  // -- SIMPLIFIED CONTROLLERS --
  final _vehicleDetailsController =
      TextEditingController(); // This is now the main description field
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _mobileController = TextEditingController();
  // _payYourFeesController and _isConsignment are no longer needed

  @override
  void initState() {
    super.initState();
    _nameController.text = appStore.name!;
    _mobileController.text = appStore.number!;
  }

  @override
  void dispose() {
    _vehicleDetailsController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _mobileController.dispose();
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

  /// --- UPDATED SUBMIT FUNCTION ---
  void _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    appStore.setLoading(true);

    try {
      String getSubType() {
        switch (widget.initialType) {
          case VehicleType.twoAndThreeWheeler:
            return 'two_three_wheeler';
          case VehicleType.fourWheeler:
            return 'four_wheeler';
          case VehicleType.other:
            return 'other_vehicle';
        }
      }

      Map<String, dynamic> data = {
        'request_type': 'vehicle_request',
        'sub_type': getSubType(),
        'address': _selectedLocation?.address ?? '',
        'latitude': _selectedLocation?.latitude ?? 0,
        'longitude': _selectedLocation?.longitude ?? 0,

        // The main description/details now come from this single controller
        'details': _vehicleDetailsController.text.trim(),

        'requester_name': _nameController.text.trim(),
        'requester_address': _addressController.text.trim(),
        'requester_mobile': _mobileController.text.trim(),

        // Default values for fields not on this form
        'is_consignment_request': false,
      };

      await createRequest(data);

      if (mounted) {
        toast('Your Vehicle Request has been Submitted!',
            bgColor: Colors.green);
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
    final String title = widget.initialType == VehicleType.other
        ? 'Request Other Vehicle'
        : widget.initialType == VehicleType.fourWheeler
            ? 'Request a 4 Wheeler'
            : 'Request a 2/3 Wheeler';

    // --- DYNAMIC PLACEHOLDER TEXT ---
    final String detailsLabel = widget.initialType == VehicleType.other
        ? 'Vehicle Details (e.g., Tractor, Eicher)'
        : widget.initialType == VehicleType.fourWheeler
            ? 'Car Details (e.g., Maruti Swift, 2022, VXI)'
            : 'Bike/Scooter Details (e.g., Honda Activa 6G)';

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
                    _buildSectionTitle('Your Vehicle Requirement'),
                    _buildLocationPicker('Desired Location (Optional)'),

                    // --- SIMPLIFIED FORM FIELD ---
                    // This single text field is now used for all vehicle types.
                    // _buildTextField(
                    //   _vehicleDetailsController,
                    //   detailsLabel, // Use the dynamic placeholder text
                    //   Icons.info_outline,
                    //   maxLines: 3,
                    // ),

                    // const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Your Contact Details'),
                    _buildTextField(
                        _nameController, 'Full Name', Icons.person_outline),
                    _buildTextField(_addressController, 'Current Address',
                        Icons.home_work_outlined),
                    _buildTextField(_mobileController, 'Mobile Number',
                        Icons.phone_android_outlined,
                        keyboardType: TextInputType.phone),
                    const Divider(height: 10, thickness: 0.5),
                    Text(
                      'Note: Registration for six month',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontStyle: FontStyle.italic,
                        color:
                            Colors.grey[700], // A subtle, readable grey color
                      ),
                    ),
                    const Divider(height: 20, thickness: 0.5),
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

  // All helper widgets are unchanged.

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
              borderSide: const BorderSide(color: Colors.blue, width: 2.0)),
          errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.red.shade700, width: 2.0)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.red.shade700, width: 2.0)),
        ),
        validator: (value) =>
            (value == null || value.isEmpty) ? 'Please enter $label' : null,
      ),
    );
  }
}
