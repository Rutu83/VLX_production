import 'dart:io'; // For File

import 'package:dotted_border/dotted_border.dart'; // For the "add image" button
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:nb_utils/nb_utils.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/list_property.dart'; // Using the same Listing model
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';
import 'package:path/path.dart' as p;

// Enum for Vehicle Condition
enum VehicleCondition { new_vehicle, resale }

class EditVehicleListingScreen extends StatefulWidget {
  final Listing listing;
  const EditVehicleListingScreen({super.key, required this.listing});

  @override
  State<EditVehicleListingScreen> createState() =>
      _EditVehicleListingScreenState();
}

class _EditVehicleListingScreenState extends State<EditVehicleListingScreen> {
  final _formKey = GlobalKey<FormState>();

  // --- STATE FOR IMAGE MANAGEMENT ---
  // final _picker = ImagePicker();
  // This list holds both existing image URLs (String) and new image Files (File)
  final List<dynamic> _images = [];

  // --- CONTROLLERS FOR VEHICLE FIELDS ---
  final _priceController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _mobileController = TextEditingController();

  LocationData? _selectedLocation;
  VehicleCondition _condition = VehicleCondition.new_vehicle;

  @override
  void initState() {
    super.initState();
    _prefillData();
  }

  void _prefillData() {
    final l = widget.listing;
    _priceController.text = l.price?.toStringAsFixed(0) ?? '';
    _brandController.text = l.vehicleCompany ?? '';
    _modelController.text = l.vehicleBrand ?? '';
    _yearController.text = l.modelYear?.toString() ?? '';
    _descriptionController.text = l.description ?? '';

    _nameController.text = l.sellerName;
    _addressController.text = l.sellerAddress ?? '';
    _mobileController.text = l.sellerMobile;

    if (l.latitude != null && l.longitude != null && l.address != null) {
      _selectedLocation = LocationData(
          latitude: l.latitude!, longitude: l.longitude!, address: l.address!);
    }

    if (l.condition != null) {
      _condition = l.condition == 'new_vehicle'
          ? VehicleCondition.new_vehicle
          : VehicleCondition.resale;
    }

    // Pre-fill existing images
    if (l.images != null) {
      _images.addAll(l.images!);
    }
  }

  @override
  void dispose() {
    // Dispose all controllers
    _priceController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _descriptionController.dispose();
    _nameController.dispose();
    _addressController.dispose();
    _mobileController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.of(context).push<LocationData>(
      MaterialPageRoute(builder: (ctx) => const LocationPickerScreen()),
    );
    if (result == null) return;
    setState(() => _selectedLocation = result);
  }

  // This assumes you have a state variable like: final List<File> _images = [];

  Future<void> _pickImages() async {
    try {
      // 1. PICK: Use file_picker to select multiple images
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.image,
      );

      if (result != null) {
        // A temporary list to hold the newly compressed files
        final List<File> newCompressedImages = [];
        final tempDir = await getTemporaryDirectory();

        // 2. COMPRESS: Loop through each picked file and compress it
        for (final path in result.paths) {
          if (path != null) {
            // Create a unique target path in the temporary directory for the compressed file
            final String targetPath = p.join(tempDir.path, "${DateTime.now().millisecondsSinceEpoch}-${p.basename(path)}");

            // Compress the file at the original path and save it to the target path
            final XFile? compressedXFile = await FlutterImageCompress.compressAndGetFile(
              path,
              targetPath,
              quality: 80, // Your desired quality
            );

            if (compressedXFile != null) {
              newCompressedImages.add(File(compressedXFile.path));
            }
          }
        }

        // 3. UPDATE STATE: Add all the new compressed files to the state list at once
        if (newCompressedImages.isNotEmpty) {
          setState(() {
            _images.addAll(newCompressedImages);
          });
        }
      } else {
        // User canceled the picker
        log('User canceled picking images.');
      }
    } catch (e) {
      toast('Error picking images: ${e.toString()}', bgColor: Colors.red);
    }
  }

  void _updateForm() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    if (_selectedLocation == null) {
      toast('Please select the vehicle location.');
      return;
    }
    if (_images.isEmpty) {
      toast('Please add at least one image of the vehicle.');
      return;
    }

    appStore.setLoading(true);

    try {
      // 1. Prepare text data (Map<String, String>)
      final Map<String, String> requestData = {
        'listing_type': 'vehicle',
        'vehicle_type': widget.listing.listingType ?? '', // e.g., 'two_wheeler'
        'price': _priceController.text.trim(),
        'brand': _brandController.text.trim(),
        'model': _modelController.text.trim(),
        'year_of_purchase': _yearController.text.trim(),
        'description': _descriptionController.text.trim(),
        'condition': _condition.name,
        'address': _selectedLocation!.address!,
        'latitude': _selectedLocation!.latitude.toString(),
        'longitude': _selectedLocation!.longitude.toString(),
        'seller_name': _nameController.text.trim(),
        'seller_address': _addressController.text.trim(),
        'seller_mobile': _mobileController.text.trim(),
      };

      // 2. Separate images into "new" and "to keep"
      final List<File> newImages = [];
      final List<String> imagesToKeep = [];
      for (var image in _images) {
        if (image is File) {
          newImages.add(image);
        } else if (image is String) {
          imagesToKeep.add(image);
        }
      }

      // 3. Call the same multipart API function used by property editing
      await updateListing(
        listingId: widget.listing.id,
        requestData: requestData,
        newImages: newImages,
        imagesToKeep: imagesToKeep,
      );

      if (mounted) {
        toast('Listing Updated Successfully!', bgColor: Colors.green);
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      toast('Update Failed: ${e.toString()}', bgColor: Colors.red);
    } finally {
      if (mounted) appStore.setLoading(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String title = 'Edit ${widget.listing.listingType?.capitalizeFirstLetter()} Listing';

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
                    _buildTextField(_priceController, 'Price (₹)',
                        Icons.currency_rupee_outlined,
                        keyboardType: TextInputType.number),
                    _buildTextField(_brandController, 'Brand (e.g., Honda)',
                        Icons.branding_watermark_outlined),
                    _buildTextField(_modelController, 'Model (e.g., Activa 6G)',
                        Icons.directions_car_filled_outlined),
                    _buildTextField(
                        _yearController, 'Year of Purchase', Icons.event,
                        keyboardType: TextInputType.number),
                    const SizedBox(height: 16),
                    _buildVehicleConditionSelector(),
                    _buildTextField(_descriptionController, 'Description',
                        Icons.description_outlined,
                        maxLines: 4),
                    const SizedBox(height: 16),
                    _buildSectionTitle('Vehicle Images'),
                    _buildImagePickerSection(),
                    const Divider(height: 50, thickness: 0.5),
                    _buildSectionTitle('Your Contact Details'),
                    _buildTextField(
                        _nameController, 'Your Name', Icons.person_outline),
                    _buildTextField(_addressController, 'Your Address',
                        Icons.home_work_outlined),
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

  // --- HELPER WIDGETS (Themed with Blue) ---

  Widget _buildImagePickerSection() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: _images.length + 1,
      itemBuilder: (context, index) {
        if (index == _images.length) {
          // The "Add Image" button
          return DottedBorder(
            color: Colors.blue,
            strokeWidth: 2,
            dashPattern: const [6, 4],
            borderType: BorderType.RRect,
            radius: const Radius.circular(12),
            child: InkWell(
              onTap: _pickImages,
              borderRadius: BorderRadius.circular(12),
              child: const Center(
                child: Icon(Icons.add_a_photo_outlined,
                    color: Colors.blue, size: 36),
              ),
            ),
          );
        }

        final image = _images[index];
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Display image from File or Network
              if (image is File)
                Image.file(image, fit: BoxFit.cover)
              else if (image is String)
                Image.network(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.error),
                ),
              // Delete button overlay
              Positioned(
                top: 4,
                right: 4,
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _images.removeAt(index);
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.black54,
                      shape: BoxShape.circle,
                    ),
                    child:
                        const Icon(Icons.close, color: Colors.white, size: 16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVehicleConditionSelector() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text("Vehicle Condition",
          style:
              GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 12),
      Row(children: [
        _buildChoiceChip<VehicleCondition>(
            label: 'New',
            value: VehicleCondition.new_vehicle,
            groupValue: _condition,
            onChanged: (v) => setState(() => _condition = v!)),
        _buildChoiceChip<VehicleCondition>(
            label: 'Used',
            value: VehicleCondition.resale,
            groupValue: _condition,
            onChanged: (v) => setState(() => _condition = v!)),
      ])
    ]);
  }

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

  Widget _buildTextField(
      TextEditingController controller, String label, IconData icon,
      {TextInputType keyboardType = TextInputType.text,
      bool isRequired = true,
      int maxLines = 1}) {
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
