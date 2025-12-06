// lib/screens/vehicle/add_vehicle_form_screen.dart

import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class AddVehicleFormScreen extends StatefulWidget {
  final VehicleType initialType;
  const AddVehicleFormScreen({super.key, required this.initialType});

  @override
  State<AddVehicleFormScreen> createState() => _AddVehicleFormScreenState();
}

class _AddVehicleFormScreenState extends State<AddVehicleFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Common State
  LocationData? _selectedLocation;
  List<XFile> _selectedImages = [];

  // 2/3/4 Wheeler State
  FuelType _fuelType = FuelType.petrol;
  OwnerNumber _ownerNumber = OwnerNumber.first;

  // Controllers for all fields
  final _vehicleNameController = TextEditingController();
  final _companyController = TextEditingController();
  final _modelYearController = TextEditingController();
  final _kilometersController = TextEditingController();
  final _vehicleNoController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _payYourFeesController = TextEditingController();
  final _addressController = TextEditingController();
  // final _nationalityController = TextEditingController();
  // final _casteController = TextEditingController();
  // final _religionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = appStore.name!;
    _mobileController.text = appStore.number!;
  }

  @override
  void dispose() {
    _vehicleNameController.dispose();
    _companyController.dispose();
    _modelYearController.dispose();
    _kilometersController.dispose();
    _vehicleNoController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _nameController.dispose();
    _mobileController.dispose();
    _payYourFeesController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<LocationData>(
      MaterialPageRoute(builder: (ctx) => const LocationPickerScreen()),
    );
    if (result != null) setState(() => _selectedLocation = result);
  }

  Future<void> _pickImages() async {
    // --- This part remains exactly the same ---
    if (_selectedImages.length >= 3) {
      toast('You can only upload a maximum of 3 photos.');
      return;
    }

    // --- This is the new part using file_picker ---
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.image, // This ensures only images can be selected
    );

    // If the user picked files, convert them to a List<XFile>
    if (result != null) {
      final List<XFile> newImages = result.paths
          .where((path) => path != null) // Filter out any potential null paths
          .map((path) => XFile(path!))   // Convert each path string to an XFile
          .toList();

      // --- All of your original logic below this line works perfectly ---
      if (newImages.isNotEmpty) {
        int remainingSlots = 3 - _selectedImages.length;
        int itemsToAddCount = min(newImages.length, remainingSlots);
        List<XFile> imagesToAdd = newImages.sublist(0, itemsToAddCount);

        setState(() {
          _selectedImages.addAll(imagesToAdd);
        });

        if (newImages.length > remainingSlots) {
          toast(
            'Limit of 3 photos reached. Added the first $remainingSlots photo(s).',
            gravity: ToastGravity.TOP,
          );
        }
      }
    } else {
      // User canceled the picker
      log("User canceled the image picker.");
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  void _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      toast('Please select vehicle location.');
      return;
    }
    if (_selectedImages.isEmpty) {
      toast('Please upload at least one photo.');
      return;
    }

    appStore.setLoading(true);

    try {
      String getPropertyType() {
        switch (widget.initialType) {
          case VehicleType.twoAndThreeWheeler:
            return 'two_three_wheeler';
          case VehicleType.fourWheeler:
            return 'four_wheeler';
          case VehicleType.other:
            return 'other_vehicle';
        }
      }

      Map<String, String> data = {
        'listing_type': 'vehicle',
        'property_type': getPropertyType(),
        'address': _selectedLocation!.address!,
        'latitude': _selectedLocation!.latitude.toString(),
        'longitude': _selectedLocation!.longitude.toString(),
        'price': _priceController.text.trim(),
        'description': _descriptionController.text.trim(),
        'seller_name': _nameController.text.trim(),
        'seller_mobile': _mobileController.text.trim(),
        'seller_address': _addressController.text.trim(),
      };

      if (widget.initialType == VehicleType.other) {
        data['vehicle_brand'] = _vehicleNameController.text.trim();
        data['fees_paid'] = _payYourFeesController.text.trim();
        data['model_year'] = _modelYearController.text.trim();
        data['kms_driven'] = _kilometersController.text.trim();
        data['vehicle_number'] = _vehicleNoController.text.trim();
        data['fuel_type'] = _fuelType.name;
        data['owner_number'] = _ownerNumber.name == 'first'
            ? '1st'
            : _ownerNumber.name == 'second'
                ? '2nd'
                : '3rd';
      } else {
        data['vehicle_brand'] = _vehicleNameController.text.trim();
        data['vehicle_company'] = _companyController.text.trim();
        data['model_year'] = _modelYearController.text.trim();
        data['kms_driven'] = _kilometersController.text.trim();
        data['vehicle_number'] = _vehicleNoController.text.trim();

        // Fuel and Owner number are always present for 2/3/4 wheelers now
        data['fuel_type'] = _fuelType.name;
        data['owner_number'] = _ownerNumber.name == 'first'
            ? '1st'
            : _ownerNumber.name == 'second'
                ? '2nd'
                : '3rd';
      }

      await createListing(data, _selectedImages);

      if (mounted) {
        toast('Vehicle Listed Successfully! It will be reviewed by our team.',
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
    final bool isOtherVehicle = widget.initialType == VehicleType.other;
    final String title = isOtherVehicle
        ? 'List Other Vehicle'
        : (widget.initialType == VehicleType.fourWheeler
            ? 'List Your 4 Wheeler'
            : 'List Your 2/3 Wheeler');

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
                    _buildSectionTitle('Vehicle Details'),
                    _buildLocationPicker('Vehicle Location'),
                    if (isOtherVehicle)
                      _buildOtherVehicleFields()
                    else
                      _buildStandardVehicleFields(),
                    const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Your Contact Details'),
                    _buildTextField(
                        _nameController, 'Your Name', Icons.person_outline),
                    _buildTextField(_addressController, 'Your Current Address',
                        Icons.home_work_outlined),
                    _buildTextField(_mobileController, 'Your Mobile Number',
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

  /// Builds the detailed form for 2, 3, and 4 wheelers.
  Widget _buildStandardVehicleFields() {
    return Column(
      children: [
        _buildTextField(_companyController, 'Company (e.g., Maruti Suzuki)',
            Icons.factory_outlined),
        _buildTextField(_vehicleNameController,
            'Vehicle Brand/Name (e.g., Swift Dzire)', Icons.drive_eta_outlined),
        _buildFuelTypeSelector(), // Always show for standard vehicles
        Row(
          children: [
            Expanded(
                child: _buildTextField(_modelYearController, 'Model Year',
                    Icons.calendar_today_outlined,
                    keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(
                child: _buildTextField(
                    _kilometersController, 'KMs Driven', Icons.speed_outlined,
                    keyboardType: TextInputType.number)),
          ],
        ),
        _buildTextField(_vehicleNoController,
            'Vehicle Number (e.g., GJ01AB1234)', Icons.pin_outlined),
        _buildOwnerNumberSelector(), // Always show for standard vehicles
        _buildTextField(
            _priceController, 'Expected Price', Icons.currency_rupee_rounded,
            keyboardType: TextInputType.number),
        _buildTextField(
            _descriptionController,
            'Description (Condition, features, etc.)',
            Icons.description_outlined,
            maxLines: 3),
        const SizedBox(height: 24),
        _buildPhotoPicker(),
      ],
    );
  }

  /// Builds the simplified form for "Other Vehicles" based on the diagram.
  Widget _buildOtherVehicleFields() {
    return Column(
      children: [
        _buildTextField(_vehicleNameController,
            'Vehicle Name / Brand (e.g., Tractor)', Icons.agriculture_outlined),
        _buildFuelTypeSelector(), // <-- ADDED HERE
        Row(
          children: [
            Expanded(
                child: _buildTextField(_modelYearController, 'Model Year',
                    Icons.calendar_today_outlined,
                    keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(
                child: _buildTextField(
                    _kilometersController, 'KMs Driven', Icons.speed_outlined,
                    keyboardType: TextInputType.number)),
          ],
        ),
        _buildTextField(_vehicleNoController,
            'Vehicle Number (e.g., GJ01AB1234)', Icons.pin_outlined),
        _buildOwnerNumberSelector(), // <-- ADDED HERE
        _buildTextField(
            _priceController, 'Expected Price', Icons.currency_rupee_rounded,
            keyboardType: TextInputType.number),
        _buildTextField(
            _descriptionController, 'Description', Icons.description_outlined,
            maxLines: 3),
        const SizedBox(height: 24),
        _buildPhotoPicker(),
      ],
    );
  }

  // Helper widget for text fields
  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool isRequired = true,
  }) {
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
            validator: (value) {
              if (isRequired && (value == null || value.isEmpty)) {
                return 'This field is required';
              }
              return null;
            }));
  }

  // All other helper widgets are unchanged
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

  Widget _buildFuelTypeSelector() {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("Fuel Type",
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(children: [
            _buildChoiceChip<FuelType>(
                label: 'Petrol',
                value: FuelType.petrol,
                groupValue: _fuelType,
                onChanged: (v) => setState(() => _fuelType = v)),
            _buildChoiceChip<FuelType>(
                label: 'Diesel',
                value: FuelType.diesel,
                groupValue: _fuelType,
                onChanged: (v) => setState(() => _fuelType = v)),
            _buildChoiceChip<FuelType>(
                label: 'CNG',
                value: FuelType.cng,
                groupValue: _fuelType,
                onChanged: (v) => setState(() => _fuelType = v))
          ])
        ]));
  }

  Widget _buildOwnerNumberSelector() {
    return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("Owner Number",
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(children: [
            _buildChoiceChip<OwnerNumber>(
                label: '1st',
                value: OwnerNumber.first,
                groupValue: _ownerNumber,
                onChanged: (v) => setState(() => _ownerNumber = v)),
            _buildChoiceChip<OwnerNumber>(
                label: '2nd',
                value: OwnerNumber.second,
                groupValue: _ownerNumber,
                onChanged: (v) => setState(() => _ownerNumber = v)),
            _buildChoiceChip<OwnerNumber>(
                label: '3rd',
                value: OwnerNumber.third,
                groupValue: _ownerNumber,
                onChanged: (v) => setState(() => _ownerNumber = v))
          ])
        ]));
  }

  Widget _buildPhotoPicker() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildSectionTitle('Vehicle Photos'),
      const SizedBox(height: 4),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.withOpacity(0.3))),
        child: _selectedImages.isEmpty
            // MODIFIED: Show a large button only when no images are selected.
            ? GestureDetector(
                onTap: _pickImages,
                child: Column(children: [
                  const Icon(Icons.add_a_photo_outlined,
                      size: 50, color: Colors.blue),
                  const SizedBox(height: 12),
                  Text('Tap to Upload Photos',
                      style: GoogleFonts.poppins(
                          color: Colors.blue.shade800,
                          fontWeight: FontWeight.w600,
                          fontSize: 16)),
                  const SizedBox(height: 4),
                  // MODIFIED: Updated helper text for the correct limit.
                  Text('Add up to 3 images',
                      style: GoogleFonts.poppins(
                          color: Colors.grey[600], fontSize: 12))
                ]),
              )
            // MODIFIED: Show a grid of images plus an "add more" button.
            : Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  // List of selected image thumbnails
                  ...List.generate(_selectedImages.length, (index) {
                    return Stack(children: [
                      ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(File(_selectedImages[index].path),
                              width: 80, height: 80, fit: BoxFit.cover)),
                      Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                              onTap: () => _removeImage(index),
                              child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.6),
                                      shape: BoxShape.circle),
                                  child: const Icon(Icons.close,
                                      color: Colors.white, size: 14))))
                    ]);
                  }),

                  // ADDED: Conditionally show the "add more" button.
                  if (_selectedImages.length < 3)
                    GestureDetector(
                      onTap: _pickImages,
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.blue.shade200,
                            width: 1.5,
                          ),
                        ),
                        child: const Icon(Icons.add_a_photo_outlined,
                            color: Colors.blue, size: 30),
                      ),
                    ),
                ],
              ),
      ),
    ]);
  }

  Widget _buildSubmitSection() {
    return Column(children: [
      Container(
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
              icon:
                  const Icon(Icons.cloud_upload_outlined, color: Colors.white),
              label: Text('Submit Listing',
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: appStore.isLoading ? null : _submitForm,
              style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)))))
    ]);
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
}
