// lib/screens/dashboard/pages/edit_rental_listing_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/model/list_property.dart'; // Use the correct Listing model
import 'package:vlx_property/network/rest_api.dart'; // Import rest_api
import 'package:vlx_property/utils/colors.dart'; // Import for primaryColor
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class EditRentalListingScreen extends StatefulWidget {
  // --- MODIFIED: Use the correct Listing model ---
  final Listing listing;
  const EditRentalListingScreen({super.key, required this.listing});

  @override
  State<EditRentalListingScreen> createState() =>
      _EditRentalListingScreenState();
}

class _EditRentalListingScreenState extends State<EditRentalListingScreen> {
  final _formKey = GlobalKey<FormState>();

  // --- MODIFIED: State for API call ---
  bool _isLoading = false;

  LocationData? _selectedLocation;
  List<dynamic> _images = [];
  late PropertyType _propertyType;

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
    final item = widget.listing;

    // --- MODIFIED: Pre-fill form from Listing object ---
    if (item.latitude != null && item.longitude != null) {
      _selectedLocation = LocationData(
        latitude: item.latitude!,
        longitude: item.longitude!,
        address: item.address ?? '',
      );
    }
    _images = List.from(item.images ?? []);
    _propertyType = PropertyType.values.firstWhere(
      (e) => e.name == item.propertyType,
      orElse: () => PropertyType.residential,
    );

    _approxRentController.text = item.price?.toStringAsFixed(0) ?? '';
    _descriptionController.text = item.description ?? '';
    _nameController.text = item.sellerName;
    _addressController.text = item.sellerAddress ?? '';
    _casteController.text = item.sellerCaste ?? '';
    _religionController.text = item.sellerReligion ?? '';
    _nationalityController.text = item.sellerNationality ?? '';
    _mobileController.text = item.sellerMobile;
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
    // Use FilePicker to allow the user to select multiple images.
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.image, // Restrict the file picker to only show images
    );

    // Check if the user selected any files.
    if (result != null) {
      // Convert the FilePicker result (List<PlatformFile>) to the
      // List<XFile> format your code already uses.
      final List<XFile> newImages = result.paths
          .where((path) => path != null) // Ensure the path isn't null
          .map((path) => XFile(path!))   // Convert the path string to an XFile
          .toList();

      // This part of your logic remains unchanged.
      if (newImages.isNotEmpty) {
        setState(() => _images.addAll(newImages));
      }
    } else {
      // User canceled the picker
      log('User canceled picking images.');
    }
  }

  // --- MODIFIED: Integrated the API call ---
  Future<void> _updateForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedLocation == null || _images.isEmpty) {
      toast('Please provide location and at least one photo.');
      return;
    }

    setState(() => _isLoading = true);

    final List<String> imagesToKeep = _images.whereType<String>().toList();
    final List<File> newImageFiles =
        _images.whereType<XFile>().map((xfile) => File(xfile.path)).toList();

    // Prepare the request data map
    final Map<String, String> requestData = {};
    void addField(String key, String? value) {
      if (value != null && value.isNotEmpty) {
        requestData[key] = value;
      }
    }

    // Basic rental info
    addField('address', _selectedLocation!.address);
    addField('latitude', _selectedLocation!.latitude.toString());
    addField('longitude', _selectedLocation!.longitude.toString());
    addField('description', _descriptionController.text);
    addField('price', _approxRentController.text); // 'price' field for rent

    // Seller Info
    addField('seller_name', _nameController.text);
    addField('seller_mobile', _mobileController.text);
    addField('seller_address', _addressController.text);
    addField('seller_caste', _casteController.text);
    addField('seller_religion', _religionController.text);
    addField('seller_nationality', _nationalityController.text);

    try {
      final response = await updateListing(
        listingId: widget.listing.id,
        requestData: requestData,
        newImages: newImageFiles,
        imagesToKeep: imagesToKeep,
      );
      toast(response['message'], bgColor: Colors.green);
      Navigator.of(context).pop(true);
    } catch (e) {
      toast('Failed to update rental: ${e.toString()}', bgColor: Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = _propertyType == PropertyType.commercial
        ? 'Edit Commercial Rental'
        : 'Edit Residential Rental';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(title,
            style: GoogleFonts.poppins(
                color: Colors.black, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Rental Property Details'),
              _buildLocationPicker(),
              _buildTextField(_approxRentController, 'Approx. Rent (Monthly)',
                  Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number),
              _buildTextField(_descriptionController, 'Description',
                  Icons.description_outlined,
                  maxLines: 4, isRequired: false),
              const SizedBox(height: 16),
              _buildPhotoPicker(),
              const Divider(height: 40, thickness: 1),
              _buildSectionTitle('Your Personal Details'),
              _buildTextField(
                  _nameController, 'Full Name', Icons.person_outline),
              _buildTextField(_addressController, 'Current Address',
                  Icons.home_work_outlined),
              _buildTextField(
                  _casteController, 'Caste (Optional)', Icons.group_outlined,
                  isRequired: false),
              _buildTextField(_religionController, 'Religion (Optional)',
                  Icons.mosque_outlined,
                  isRequired: false),
              _buildTextField(_nationalityController, 'Nationality (Optional)',
                  Icons.flag_outlined,
                  isRequired: false),
              _buildTextField(
                  _mobileController, 'Mobile Number', Icons.phone_outlined,
                  keyboardType: TextInputType.phone),
              const Divider(height: 40, thickness: 1),
              _buildSubmitSection(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoPicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Property Photos",
            style:
                GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [
              if (_images.isEmpty)
                Text("Please add at least one photo.",
                    style: GoogleFonts.poppins(color: Colors.grey.shade600)),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _images.map((image) {
                  Widget imageWidget;
                  if (image is String) {
                    imageWidget = Image.network(image,
                        width: 80, height: 80, fit: BoxFit.cover);
                  } else if (image is XFile) {
                    imageWidget = Image.file(File(image.path),
                        width: 80, height: 80, fit: BoxFit.cover);
                  } else {
                    imageWidget = const SizedBox(width: 80, height: 80);
                  }
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: imageWidget,
                      ),
                      Positioned(
                        top: -12,
                        right: -12,
                        child: IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.remove_circle,
                              color: Colors.red, size: 24),
                          onPressed: () =>
                              setState(() => _images.remove(image)),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _pickImages,
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text('Add More Photos', style: GoogleFonts.poppins()),
                style: OutlinedButton.styleFrom(foregroundColor: primaryColor),
              )
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubmitSection() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: primaryColor),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(
                      'Note: Platform fees are applicable for new deal only.',
                      style: GoogleFonts.poppins(fontSize: 13))),
            ],
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.cloud_upload_outlined),
            label: Text('Update Listing',
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            onPressed: _isLoading ? null : _updateForm,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: primaryColor,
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
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Text(title,
          style:
              GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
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
            prefixIcon: const Icon(Icons.location_on_outlined),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: Text(
            _selectedLocation?.address ?? 'Tap to select from map',
            style: GoogleFonts.poppins(
                color: _selectedLocation == null
                    ? Colors.grey.shade600
                    : Colors.black87),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {int maxLines = 1,
      TextInputType keyboardType = TextInputType.text,
      bool isRequired = true}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLines: maxLines,
          style: GoogleFonts.poppins(),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          validator: (value) {
            if (isRequired && (value == null || value.isEmpty)) {
              return 'Please enter $label';
            }
            return null;
          }),
    );
  }
}
