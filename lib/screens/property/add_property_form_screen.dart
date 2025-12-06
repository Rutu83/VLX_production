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

class AddPropertyFormScreen extends StatefulWidget {
  final PropertyType initialType;
  const AddPropertyFormScreen({super.key, required this.initialType});

  @override
  State<AddPropertyFormScreen> createState() => _AddPropertyFormScreenState();
}

class _AddPropertyFormScreenState extends State<AddPropertyFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // State variables
  LocationData? _selectedLocation;
  List<XFile> _selectedImages = [];
  PropertyCondition _residentialCondition = PropertyCondition.isNew;
  CommercialSubType _commercialType = CommercialSubType.plot;
  PropertyCondition _commercialHouseCondition = PropertyCondition.isNew;

  // Controllers
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _casteController = TextEditingController();
  final _religionController = TextEditingController();
  final _nationalityController = TextEditingController();
  final _mobileController = TextEditingController();
  final _areaSqFtController = TextEditingController();
  final _areaAcreController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = appStore.name!;
    _mobileController.text = appStore.number!;
  }

  @override
  void dispose() {
    _priceController.dispose();
    _descriptionController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _casteController.dispose();
    _religionController.dispose();
    _nationalityController.dispose();
    _mobileController.dispose();
    _areaSqFtController.dispose();
    _areaAcreController.dispose();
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

  /// --- SUBMIT FUNCTION WITH CORRECTED LOGIC ---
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
      // --- Gather common data ---
      Map<String, String> data = {
        'listing_type': 'property',
        'property_type': widget.initialType == PropertyType.commercial
            ? 'commercial'
            : 'residential',
        'address': _selectedLocation!.address!,
        'latitude': _selectedLocation!.latitude.toString(),
        'longitude': _selectedLocation!.longitude.toString(),
        'description': _descriptionController.text.trim(),
        'seller_name': _nameController.text.trim(),
        'seller_address': _addressController.text.trim(),
        'seller_caste': _casteController.text.trim(),
        'seller_religion': _religionController.text.trim(),
        'seller_nationality': _nationalityController.text.trim(),
        'seller_mobile': _mobileController.text.trim(),
      };

      // --- Add form-specific data dynamically ---
      data['price'] = _priceController.text.trim();

      if (widget.initialType == PropertyType.residential) {
        // 'condition' is ALWAYS present for Residential
        data['condition'] =
            _residentialCondition == PropertyCondition.isNew ? 'new' : 'resell';
      } else {
        // Commercial
        data['commercial_subtype'] = _commercialType.name;

        if (_commercialType == CommercialSubType.plot) {
          data['area_sqft'] = _areaSqFtController.text.trim();
          // Do NOT add 'condition'
        } else if (_commercialType == CommercialSubType.land) {
          data['area_acre'] = _areaAcreController.text.trim();
          // Do NOT add 'condition'
        } else if (_commercialType == CommercialSubType.commercial_house) {
          // 'condition' IS present for a Commercial House
          data['condition'] =
              _commercialHouseCondition == PropertyCondition.isNew
                  ? 'new'
                  : 'resell';
        }
      }

      // --- Call the API ---
      await createListing(data, _selectedImages);

      if (mounted) {
        toast('Property Listed Successfully! It will be reviewed by our team.',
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
    bool isCommercial = widget.initialType == PropertyType.commercial;
    String title =
        isCommercial ? 'List Commercial Property' : 'List Residential Property';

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
                    _buildSectionTitle('Property Details'),
                    _buildLocationPicker(),
                    if (isCommercial)
                      _buildCommercialFields()
                    else
                      _buildResidentialFields(),
                    _buildTextField(_descriptionController, 'Description',
                        Icons.description_outlined,
                        maxLines: 4),
                    const SizedBox(height: 24),
                    _buildPhotoPicker(),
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
                  child: CircularProgressIndicator(color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // All the helper widgets (_buildChoiceChip, _buildResidentialFields, etc.) remain unchanged
  // from your original code. I am including them here for completeness.

  Widget _buildChoiceChip<T>({
    required String label,
    required T value,
    required T groupValue,
    required Function(T) onChanged,
  }) {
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
              width: 1.5,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.blue.withOpacity(0.3),
                      blurRadius: 5,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: isSelected ? Colors.white : Colors.black87,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResidentialFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text("Condition",
            style:
                GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildChoiceChip<PropertyCondition>(
              label: 'New',
              value: PropertyCondition.isNew,
              groupValue: _residentialCondition,
              onChanged: (v) => setState(() => _residentialCondition = v),
            ),
            _buildChoiceChip<PropertyCondition>(
              label: 'Resell',
              value: PropertyCondition.isResell,
              groupValue: _residentialCondition,
              onChanged: (v) => setState(() => _residentialCondition = v),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildTextField(
            _priceController, 'Property Price', Icons.currency_rupee_rounded,
            keyboardType: TextInputType.number),
      ],
    );
  }

  Widget _buildCommercialFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text("Type of Commercial Property",
            style:
                GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Row(
          children: [
            _buildChoiceChip<CommercialSubType>(
              label: 'Plot',
              value: CommercialSubType.plot,
              groupValue: _commercialType,
              onChanged: (v) => setState(() => _commercialType = v),
            ),
            _buildChoiceChip<CommercialSubType>(
              label: 'Land',
              value: CommercialSubType.land,
              groupValue: _commercialType,
              onChanged: (v) => setState(() => _commercialType = v),
            ),
            _buildChoiceChip<CommercialSubType>(
              label: 'House',
              value: CommercialSubType.commercial_house,
              groupValue: _commercialType,
              onChanged: (v) => setState(() => _commercialType = v),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_commercialType == CommercialSubType.plot)
          Row(children: [
            Expanded(
                child: _buildTextField(
                    _priceController, 'Price / sq.ft', Icons.square_foot,
                    keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(
                child: _buildTextField(
                    _areaSqFtController, 'Area (sq.ft)', Icons.aspect_ratio,
                    keyboardType: TextInputType.number)),
          ]),
        if (_commercialType == CommercialSubType.land)
          Row(children: [
            Expanded(
                child: _buildTextField(
                    _priceController, 'Price / acre', Icons.landscape_outlined,
                    keyboardType: TextInputType.number)),
            const SizedBox(width: 12),
            Expanded(
                child: _buildTextField(_areaAcreController, 'Area (acre)',
                    Icons.area_chart_outlined,
                    keyboardType: TextInputType.number)),
          ]),
        if (_commercialType == CommercialSubType.commercial_house)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Condition",
                  style: GoogleFonts.poppins(
                      fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Row(children: [
                _buildChoiceChip<PropertyCondition>(
                  label: 'New',
                  value: PropertyCondition.isNew,
                  groupValue: _commercialHouseCondition,
                  onChanged: (v) =>
                      setState(() => _commercialHouseCondition = v),
                ),
                _buildChoiceChip<PropertyCondition>(
                  label: 'Resell',
                  value: PropertyCondition.isResell,
                  groupValue: _commercialHouseCondition,
                  onChanged: (v) =>
                      setState(() => _commercialHouseCondition = v),
                ),
              ]),
              const SizedBox(height: 8),
              _buildTextField(_priceController, 'Property Price',
                  Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number),
            ],
          ),
      ],
    );
  }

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
                      : Colors.black87)),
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
