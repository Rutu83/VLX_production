import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/buyer_request_model.dart'; // Correct model for a request
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class EditPropertyRequestScreen extends StatefulWidget {
  // It should accept a BuyerRequest, not a Listing
  final BuyerRequest request;
  const EditPropertyRequestScreen({super.key, required this.request});

  @override
  State<EditPropertyRequestScreen> createState() =>
      _EditPropertyRequestScreenState();
}

class _EditPropertyRequestScreenState extends State<EditPropertyRequestScreen> {
  final _formKey = GlobalKey<FormState>();

  LocationData? _selectedLocation;
  CommercialSubType _commercialType = CommercialSubType.plot;

  // Controllers match the add screen
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _casteController = TextEditingController();
  final _religionController = TextEditingController();
  final _nationalityController = TextEditingController();
  final _mobileController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _prefillData();
  }

  void _prefillData() {
    final r = widget.request;

    // Prefill from BuyerRequest model fields
    _nameController.text = r.requesterName ?? '';
    _addressController.text = r.requesterAddress ?? '';
    _casteController.text = r.requesterCaste ?? '';
    _religionController.text = r.requesterReligion ?? '';
    _nationalityController.text = r.requesterNationality ?? '';
    _mobileController.text = r.requesterMobile ?? '';

    if (r.latitude != null &&
        r.longitude != null &&
        r.address != null &&
        r.address!.isNotEmpty) {
      _selectedLocation = LocationData(
          latitude: r.latitude!, longitude: r.longitude!, address: r.address!);
    }

    if (r.commercialSubtype != null) {
      _commercialType = CommercialSubType.values.firstWhere(
        (e) => e.name == r.commercialSubtype,
        orElse: () => CommercialSubType.plot,
      );
    }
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

  void _updateForm() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLocation == null) {
      toast('Please select a desired property location.');
      return;
    }

    appStore.setLoading(true);

    try {
      bool isCommercial = widget.request.subType == 'commercial';

      Map<String, dynamic> data = {
        'request_type': widget.request.requestType,
        'sub_type': widget.request.subType,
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

      if (isCommercial) {
        data['commercial_subtype'] = _commercialType.name;
      }

      // Use the generic updateRequest function
      await updateRequest(requestId: widget.request.id, data: data);

      if (mounted) {
        toast('Request Updated Successfully!', bgColor: Colors.green);
        Navigator.of(context).pop(true); // Pop with true to signal success
      }
    } catch (e) {
      toast('Update Failed: ${e.toString()}', bgColor: Colors.red);
    } finally {
      if (mounted) {
        appStore.setLoading(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isCommercial = widget.request.subType == 'commercial';
    String title =
        isCommercial ? 'Edit Commercial Request' : 'Edit Residential Request';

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

  // --- HELPER WIDGETS ---
  // (These are copied directly from your add screen, but the submit button is updated)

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
        icon: const Icon(Icons.save_alt_rounded, color: Colors.white),
        label: Text('Save Changes',
            style:
                GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.bold)),
        onPressed: appStore.isLoading ? null : _updateForm,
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
