// lib/screens/dashboard/pages/edit_pg_hostel_listing_screen.dart

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
// --- (MODIFICATION) Import necessary packages and define the base URL ---
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:shimmer/shimmer.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/colors.dart';
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

const String BASE_IMAGE_URL = 'https://propertyvlx.in/storage/app/public/';

class EditPgHostelListingScreen extends StatefulWidget {
  final Listing listing;
  const EditPgHostelListingScreen({super.key, required this.listing});

  @override
  State<EditPgHostelListingScreen> createState() =>
      _EditPgHostelListingScreenState();
}

class _EditPgHostelListingScreenState extends State<EditPgHostelListingScreen> {
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;

  LocationData? _selectedLocation;
  List<dynamic> _images = [];
  late AccommodationType _accommodationType;

  final _approxFeesController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _ownerNameController = TextEditingController();
  final _casteController = TextEditingController();
  final _religionController = TextEditingController();
  final _nationalityController = TextEditingController();
  final _mobileController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final item = widget.listing;

    if (item.latitude != null && item.longitude != null) {
      _selectedLocation = LocationData(
        latitude: item.latitude!,
        longitude: item.longitude!,
        address: item.address ?? '',
      );
    }
    // --- (MODIFICATION) Create full URLs for existing images ---
    _images = (item.images ?? [])
        .map((relativePath) => '$BASE_IMAGE_URL$relativePath')
        .toList();

    _accommodationType = AccommodationType.values.firstWhere(
      (e) => e.name == item.propertyType,
      orElse: () => AccommodationType.pg,
    );

    _approxFeesController.text = item.price?.toStringAsFixed(0) ?? '';
    _descriptionController.text = item.description ?? '';
    _ownerNameController.text = item.sellerName;
    _casteController.text = item.sellerCaste ?? '';
    _religionController.text = item.sellerReligion ?? '';
    _nationalityController.text = item.sellerNationality ?? '';
    _mobileController.text = item.sellerMobile;
  }

  @override
  void dispose() {
    _approxFeesController.dispose();
    _descriptionController.dispose();
    _ownerNameController.dispose();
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

  Future<void> _updateForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    if (_selectedLocation == null || _images.isEmpty) {
      toast('Please provide location and at least one photo.');
      return;
    }

    setState(() => _isLoading = true);

    // --- (MODIFICATION) Correctly convert full URLs back to relative paths for the API ---
    final List<String> imagesToKeep = _images
        .whereType<String>()
        .map((fullUrl) => fullUrl.replaceFirst(BASE_IMAGE_URL, ''))
        .toList();

    final List<File> newImageFiles =
        _images.whereType<XFile>().map((xfile) => File(xfile.path)).toList();

    final Map<String, String> requestData = {};
    void addField(String key, String? value) {
      if (value != null && value.isNotEmpty) {
        requestData[key] = value;
      }
    }

    addField('address', _selectedLocation!.address);
    addField('latitude', _selectedLocation!.latitude.toString());
    addField('longitude', _selectedLocation!.longitude.toString());
    addField('description', _descriptionController.text);
    addField('price', _approxFeesController.text);
    addField('seller_name', _ownerNameController.text);
    addField('seller_mobile', _mobileController.text);
    addField('seller_address', widget.listing.sellerAddress);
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
      toast('Failed to update listing: ${e.toString()}', bgColor: Colors.red);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = _accommodationType == AccommodationType.pg
        ? 'Edit Your PG'
        : 'Edit Your Hostel';
    String locationLabel = _accommodationType == AccommodationType.pg
        ? 'PG Location'
        : 'Hostel Location';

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
              _buildSectionTitle('Accommodation Details'),
              _buildLocationPicker(locationLabel),
              _buildTextField(_approxFeesController,
                  'Approx. Fees (Per Month/Bed)', Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number),
              _buildTextField(
                  _descriptionController,
                  'Description (Amenities, Rules, etc.)',
                  Icons.description_outlined,
                  maxLines: 4,
                  isRequired: false),
              const SizedBox(height: 16),
              _buildPhotoPicker(),
              const Divider(height: 40, thickness: 1),
              _buildSectionTitle('Owner\'s Details'),
              _buildTextField(
                  _ownerNameController, 'Owner Name', Icons.person_outline),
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

  // --- (MODIFICATION) New helper widget for shimmer effect ---
  Widget _buildShimmerPlaceholder({double width = 80, double height = 80}) {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
        ),
      ),
    );
  }

  // --- (MODIFICATION) Updated this widget to use CachedNetworkImage ---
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
                    imageWidget = CachedNetworkImage(
                      imageUrl: image,
                      width: 80,
                      height: 80,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => _buildShimmerPlaceholder(),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error, size: 40),
                    );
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

  // --- The rest of the widgets are unchanged as they are working perfectly ---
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

  Widget _buildLocationPicker(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: InkWell(
        onTap: _pickLocation,
        borderRadius: BorderRadius.circular(12),
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: label,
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
