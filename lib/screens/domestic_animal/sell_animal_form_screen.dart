// lib/screens/sell_animal_form_screen.dart
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

// Enum for the animal type
enum AnimalType { cow, buffalo, other }

// Helper extension
extension StringExtension on String {
  String capitalizeFirstLetter() {
    if (isEmpty) return "";
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}

class SellAnimalFormScreen extends StatefulWidget {
  const SellAnimalFormScreen({super.key});

  @override
  State<SellAnimalFormScreen> createState() => _SellAnimalFormScreenState();
}

class _SellAnimalFormScreenState extends State<SellAnimalFormScreen> {
  final _formKey = GlobalKey<FormState>();

  LocationData? _selectedLocation;
  List<XFile> _selectedImages = [];
  AnimalType _animalType = AnimalType.cow;

  final _ageController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _otherAnimalNameController = TextEditingController();

  // --- 1. ADD CONTROLLERS FOR MISSING FIELDS ---
  final _addressController = TextEditingController();
  // final _nationalityController = TextEditingController();
  // final _casteController = TextEditingController();
  // final _religionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ownerNameController.text = appStore.name!;
    _mobileController.text = appStore.number!;
  }

  @override
  void dispose() {
    _ageController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _ownerNameController.dispose();
    _mobileController.dispose();
    _otherAnimalNameController.dispose();
    _addressController.dispose();
    // _nationalityController.dispose();
    // _casteController.dispose();
    // _religionController.dispose();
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

  // --- MODIFIED _pickImages method ---
  Future<void> _pickImages() async {
    // Prevent opening picker if we are already at the limit.
    if (_selectedImages.length >= 3) {
      toast('You can only upload a maximum of 3 photos.');
      return;
    }

    final ImagePicker picker = ImagePicker();
    final List<XFile> newImages = await picker.pickMultiImage(imageQuality: 70);

    if (newImages.isNotEmpty) {
      // Logic to only add photos up to the 3-photo limit.
      int remainingSlots = 3 - _selectedImages.length;
      int itemsToAddCount = min(newImages.length, remainingSlots);
      List<XFile> imagesToAdd = newImages.sublist(0, itemsToAddCount);

      setState(() {
        _selectedImages.addAll(imagesToAdd);
      });

      // Inform the user if they selected more than could be added.
      if (newImages.length > remainingSlots) {
        toast(
          'Limit of 3 photos reached. Added the first $remainingSlots photo(s).',
          gravity: ToastGravity.TOP,
        );
      }
    }
  }

  void _removeImage(int index) {
    setState(() {
      _selectedImages.removeAt(index);
    });
  }

  /// --- CORRECTED SUBMIT FUNCTION ---
  void _submitForm() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      toast('Please select the animal\'s location.');
      return;
    }
    if (_selectedImages.isEmpty) {
      toast('Please upload at least one photo.');
      return;
    }

    appStore.setLoading(true);

    try {
      // --- 2. Build the data map with ALL required keys from the controllers ---
      Map<String, String> data = {
        'listing_type': 'animal',
        'property_type':
            _animalType.name == 'other' ? 'other_animal' : _animalType.name,
        'address': _selectedLocation!.address!,
        'latitude': _selectedLocation!.latitude.toString(),
        'longitude': _selectedLocation!.longitude.toString(),
        'animal_age': _ageController.text.trim(),
        'price': _priceController.text.trim(),
        'description': _descriptionController.text.trim(),
        'seller_name': _ownerNameController.text.trim(),
        'seller_mobile': _mobileController.text.trim(),
        'seller_address': _addressController.text.trim(),
        // 'seller_nationality': _nationalityController.text.trim(),
        // 'seller_caste': _casteController.text.trim(),
        // 'seller_religion': _religionController.text.trim(),
        'animal_other_name': _otherAnimalNameController.text.trim(),
      };

      await createListing(data, _selectedImages);

      if (mounted) {
        toast(
          'Animal Listed Successfully! It will be reviewed by our team.',
          bgColor: Colors.green,
        );
        Navigator.of(context).pop();
      }
    } catch (e) {
      toast(
        'Submission Failed: ${e.toString()}',
        bgColor: Colors.red,
      );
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
        title: Text('List Your Animal for Sale',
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
                    _buildSectionTitle('Animal Details'),
                    _buildLocationPicker('Animal Location'),
                    const SizedBox(height: 8),
                    _buildAnimalTypeSelector(),
                    Row(
                      children: [
                        Expanded(
                          child: _buildTextField(_ageController, 'Age (Years)',
                              Icons.cake_outlined,
                              keyboardType: TextInputType.number),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildTextField(_priceController, 'Price',
                              Icons.currency_rupee_rounded,
                              keyboardType: TextInputType.number),
                        ),
                      ],
                    ),
                    _buildTextField(_descriptionController, 'Description',
                        Icons.description_outlined,
                        maxLines: 3),
                    const SizedBox(height: 24),
                    _buildPhotoPicker(),
                    const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Owner\'s Details'),
                    _buildTextField(_ownerNameController, 'Owner Name',
                        Icons.person_outline),
                    // --- 3. ADD THE MISSING TEXT FIELDS TO THE UI ---
                    _buildTextField(_addressController, "Owner's Full Address",
                        Icons.home_work_outlined),
                    // _buildTextField(_casteController, 'Caste (Optional)',
                    //     Icons.group_outlined,
                    //     isRequired: false),
                    // _buildTextField(_religionController, 'Religion (Optional)',
                    //     Icons.mosque_outlined,
                    //     isRequired: false),
                    // _buildTextField(_nationalityController, "Nationality",
                    //     Icons.flag_outlined),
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
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimalTypeSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Type of Animal',
              style: GoogleFonts.poppins(
                  fontSize: 15, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Row(
            children: AnimalType.values.map((animal) {
              return _buildChoiceChip<AnimalType>(
                label: animal.name.capitalizeFirstLetter(),
                value: animal,
                groupValue: _animalType,
                onChanged: (v) => setState(() => _animalType = v),
              );
            }).toList(),
          ),
          if (_animalType == AnimalType.other)
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: _buildTextField(
                _otherAnimalNameController,
                'Specify Animal Name',
                Icons.edit_note_rounded,
              ),
            ),
        ],
      ),
    );
  }

  // --- 4. UPDATE _buildTextField TO HANDLE OPTIONAL FIELDS ---
  Widget _buildTextField(
    TextEditingController controller,
    String label,
    IconData icon, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool isRequired = true, // New parameter for optional fields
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

  // The rest of the helper widgets are unchanged.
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

  Widget _buildPhotoPicker() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _buildSectionTitle('Animal Photos'),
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
