// lib/screens/add_rental_form_screen.dart

import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart'; // <-- 1. IMPORT MOBX
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart'; // <-- 2. IMPORT for appStore
import 'package:vlx_property/network/rest_api.dart'; // <-- 3. IMPORT for createListing
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class AddRentalFormScreen extends StatefulWidget {
  final PropertyType initialType;
  const AddRentalFormScreen({super.key, required this.initialType});

  @override
  State<AddRentalFormScreen> createState() => _AddRentalFormScreenState();
}

class _AddRentalFormScreenState extends State<AddRentalFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // State variables for the form
  LocationData? _selectedLocation;
  List<XFile> _selectedImages = [];

  // Text Editing Controllers
  final _approxRentController = TextEditingController();
  final _descriptionController = TextEditingController();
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
    _approxRentController.dispose();
    _descriptionController.dispose();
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
    if (result != null) {
      setState(() => _selectedLocation = result);
    }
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

  /// --- 5. FULLY IMPLEMENTED SUBMIT FUNCTION ---
  void _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      toast('Please select the property location.');
      return;
    }
    if (_selectedImages.isEmpty) {
      toast('Please upload at least one photo.');
      return;
    }

    appStore.setLoading(true);

    try {
      // --- 6. GATHER ALL DATA INTO A MAP ---
      Map<String, String> data = {
        'listing_type': 'rent', // Key difference from the other form
        'property_type': widget.initialType == PropertyType.commercial
            ? 'commercial'
            : 'residential',

        'address': _selectedLocation!.address!,
        'latitude': _selectedLocation!.latitude.toString(),
        'longitude': _selectedLocation!.longitude.toString(),
        'price': _approxRentController.text
            .trim(), // 'price' field holds the rent amount
        'description': _descriptionController.text.trim(),

        'seller_name': _nameController.text.trim(),
        'seller_address': _addressController.text.trim(),
        'seller_caste': _casteController.text.trim(),
        'seller_religion': _religionController.text.trim(),
        'seller_nationality': _nationalityController.text.trim(),
        'seller_mobile': _mobileController.text.trim(),
      };

      // --- 7. CALL THE GENERIC API SERVICE ---
      await createListing(data, _selectedImages);

      if (mounted) {
        toast('Rental Listed Successfully! It will be reviewed by our team.',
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
    String title = widget.initialType == PropertyType.commercial
        ? 'List Commercial Rental'
        : 'List Residential Rental';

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
                    _buildSectionTitle('Rental Property Details'),
                    _buildLocationPicker(),
                    _buildTextField(_approxRentController,
                        'Approx. Rent (Monthly)', Icons.currency_rupee_rounded,
                        keyboardType: TextInputType.number),
                    _buildTextField(_descriptionController, 'Description',
                        Icons.description_outlined,
                        maxLines: 4),
                    const SizedBox(height: 24),
                    _buildPhotoPicker(),
                    const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Your Personal Details'),
                    _buildTextField(
                        _nameController, 'Full Name', Icons.person_outline),
                    _buildTextField(_addressController, 'Current Address',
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
            // Loading Overlay
            if (appStore.isLoading)
              Container(
                color: Colors.black.withOpacity(0.5),
                child: const Center(
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // --- MODIFIED _buildPhotoPicker method ---
  Widget _buildPhotoPicker() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildSectionTitle('Property Photos'),
      const SizedBox(height: 4),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.blue.withOpacity(0.3))),
        child: _selectedImages.isEmpty
            // Show a large button only when no images are selected.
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
                  // Updated helper text for the correct limit.
                  Text('Add up to 3 images',
                      style: GoogleFonts.poppins(
                          color: Colors.grey[600], fontSize: 12))
                ]),
              )
            // Show a grid of images plus an "add more" button.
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

                  // Conditionally show the "add more" button.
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
    return Column(
      children: [
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Colors.blue, Color.fromARGB(255, 6, 94, 167)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.blue.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                )
              ]),
          child: ElevatedButton.icon(
            icon: const Icon(Icons.cloud_upload_outlined, color: Colors.white),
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
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0, top: 8.0),
      child: Row(
        children: [
          Container(
            height: 24,
            width: 5,
            decoration: BoxDecoration(
              color: Colors.blue,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 10),
          Text(title,
              style: GoogleFonts.poppins(
                  fontSize: 20, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildLocationPicker() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: InkWell(
        onTap: _pickLocation,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Property Location',
            labelStyle: GoogleFonts.poppins(color: Colors.black54),
            prefixIcon:
                const Icon(Icons.location_on_outlined, color: Colors.blue),
            filled: true,
            fillColor: Colors.blue.withOpacity(0.05),
            contentPadding:
                const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.blue, width: 2)),
          ),
          child: Text(
            _selectedLocation?.address ?? 'Tap to select location from map',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.poppins(
                fontSize: 16,
                color: _selectedLocation == null
                    ? Colors.grey.shade600
                    : Colors.black87),
          ),
        ),
      ),
    );
  }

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
