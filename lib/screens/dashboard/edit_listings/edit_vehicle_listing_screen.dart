// lib/screens/dashboard/pages/edit_vehicle_listing_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_mobx/flutter_mobx.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/colors.dart';
import 'package:vlx_property/utils/enums.dart';
import 'package:vlx_property/utils/location_picker_screen.dart';

class EditVehicleListingScreen extends StatefulWidget {
  final Listing listing;
  const EditVehicleListingScreen({super.key, required this.listing});

  @override
  State<EditVehicleListingScreen> createState() =>
      _EditVehicleListingScreenState();
}

class _EditVehicleListingScreenState extends State<EditVehicleListingScreen> {
  final _formKey = GlobalKey<FormState>();

  // State
  LocationData? _selectedLocation;
  List<dynamic> _images = []; // Handles both network Strings and local XFiles
  late VehicleType _vehicleType;
  FuelType _fuelType = FuelType.petrol;
  OwnerNumber _ownerNumber = OwnerNumber.first;

  // Controllers
  final _vehicleNameController = TextEditingController();
  final _companyController = TextEditingController();
  final _modelYearController = TextEditingController();
  final _kilometersController = TextEditingController();
  final _vehicleNoController = TextEditingController();
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final item = widget.listing;

    // Pre-fill form from Listing object
    if (item.latitude != null && item.longitude != null) {
      _selectedLocation = LocationData(
        latitude: item.latitude!,
        longitude: item.longitude!,
        address: item.address ?? '',
      );
    }
    _images = List.from(item.images ?? []);
    _vehicleType = VehicleType.values.firstWhere(
      (e) => e.name == item.propertyType,
      orElse: () => VehicleType.fourWheeler,
    );
    _fuelType = FuelType.values.firstWhere(
      (e) => e.name == item.fuelType,
      orElse: () => FuelType.petrol,
    );
    _ownerNumber = OwnerNumber.values.firstWhere(
      (e) =>
          e.name.replaceAll('second', '2nd').replaceAll('third', '3rd') ==
          item.ownerNumber,
      orElse: () => OwnerNumber.first,
    );

    _vehicleNameController.text = item.vehicleBrand ?? '';
    _companyController.text = item.vehicleCompany ?? '';
    _modelYearController.text = item.modelYear.toString() ?? '';
    _kilometersController.text = item.kmsDriven.toString() ?? '';
    _vehicleNoController.text = item.vehicleNumber ?? '';
    _priceController.text = item.price?.toStringAsFixed(0) ?? '';
    _descriptionController.text = item.description ?? '';
    _nameController.text = item.sellerName;
    _mobileController.text = item.sellerMobile;
    _addressController.text = item.sellerAddress ?? '';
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

  void _removeImage(dynamic image) {
    setState(() {
      _images.remove(image);
    });
  }

  Future<void> _updateForm() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    if (_selectedLocation == null) {
      toast('Please select vehicle location.');
      return;
    }
    if (_images.isEmpty) {
      toast('Please upload at least one photo.');
      return;
    }

    appStore.setLoading(true);

    final List<String> imagesToKeep = _images.whereType<String>().toList();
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
    addField('price', _priceController.text.trim());
    addField('description', _descriptionController.text.trim());
    addField('seller_name', _nameController.text.trim());
    addField('seller_mobile', _mobileController.text.trim());
    addField('seller_address', _addressController.text.trim());

    if (_vehicleType == VehicleType.other) {
      addField('vehicle_brand', _vehicleNameController.text.trim());
    } else {
      addField('vehicle_brand', _vehicleNameController.text.trim());
      addField('vehicle_company', _companyController.text.trim());
      addField('model_year', _modelYearController.text.trim());
      addField('kms_driven', _kilometersController.text.trim());
      addField('vehicle_number', _vehicleNoController.text.trim());
    }

    addField('fuel_type', _fuelType.name);
    addField(
        'owner_number',
        _ownerNumber.name == 'first'
            ? '1st'
            : _ownerNumber.name == 'second'
                ? '2nd'
                : '3rd');

    try {
      await updateListing(
        listingId: widget.listing.id,
        requestData: requestData,
        newImages: newImageFiles,
        imagesToKeep: imagesToKeep,
      );

      if (mounted) {
        toast('Vehicle Updated Successfully!', bgColor: Colors.green);
        Navigator.of(context).pop(true); // Return true on success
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
    final bool isOtherVehicle = _vehicleType == VehicleType.other;
    final String title = isOtherVehicle
        ? 'Edit Other Vehicle'
        : (_vehicleType == VehicleType.fourWheeler
            ? 'Edit Your 4 Wheeler'
            : 'Edit Your 2/3 Wheeler');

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

  Widget _buildStandardVehicleFields() {
    return Column(
      children: [
        _buildTextField(_vehicleNameController,
            'Vehicle Brand/Name (e.g., Swift Dzire)', Icons.drive_eta_outlined),
        _buildFuelTypeSelector(),
        _buildTextField(_companyController, 'Company (e.g., Maruti Suzuki)',
            Icons.factory_outlined),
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
        _buildOwnerNumberSelector(),
        _buildTextField(
            _priceController, 'Expected Price', Icons.currency_rupee_rounded,
            keyboardType: TextInputType.number),
        _buildTextField(
            _descriptionController,
            'Description (Condition, features, etc.)',
            Icons.description_outlined,
            maxLines: 3,
            isRequired: false),
        const SizedBox(height: 24),
        _buildPhotoPicker(),
      ],
    );
  }

  Widget _buildOtherVehicleFields() {
    return Column(
      children: [
        _buildTextField(_vehicleNameController,
            'Vehicle Name / Brand (e.g., Tractor)', Icons.agriculture_outlined),
        _buildFuelTypeSelector(),
        _buildOwnerNumberSelector(),
        _buildTextField(
            _priceController, 'Expected Price', Icons.currency_rupee_rounded,
            keyboardType: TextInputType.number),
        _buildTextField(
            _descriptionController, 'Description', Icons.description_outlined,
            maxLines: 3, isRequired: false),
        const SizedBox(height: 24),
        _buildPhotoPicker(),
      ],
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
                prefixIcon: Icon(icon, color: primaryColor),
                filled: true,
                fillColor: primaryColor.withOpacity(0.05),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: Colors.grey.shade300)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: primaryColor, width: 2.0)),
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
                    color: isSelected ? primaryColor : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: isSelected ? primaryColor : Colors.grey.shade300,
                        width: 1.5),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                                color: primaryColor.withOpacity(0.3),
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
      GestureDetector(
          onTap: _pickImages,
          child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: primaryColor.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primaryColor.withOpacity(0.3))),
              child: _images.isEmpty
                  ? Column(children: [
                      Icon(Icons.add_a_photo_outlined,
                          size: 50, color: primaryColor),
                      const SizedBox(height: 12),
                      Text('Tap to Upload Photos',
                          style: GoogleFonts.poppins(
                              color: primaryColor.shade800,
                              fontWeight: FontWeight.w600,
                              fontSize: 16)),
                      const SizedBox(height: 4),
                      Text('Add up to 10 images',
                          style: GoogleFonts.poppins(
                              color: Colors.grey[600], fontSize: 12))
                    ])
                  : Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _images.map((image) {
                        return Stack(children: [
                          ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: image is String
                                  ? Image.network(image,
                                      width: 80, height: 80, fit: BoxFit.cover)
                                  : Image.file(File((image as XFile).path),
                                      width: 80,
                                      height: 80,
                                      fit: BoxFit.cover)),
                          Positioned(
                              top: 2,
                              right: 2,
                              child: GestureDetector(
                                  onTap: () => _removeImage(image),
                                  child: Container(
                                      padding: const EdgeInsets.all(2),
                                      decoration: BoxDecoration(
                                          color: Colors.black.withOpacity(0.6),
                                          shape: BoxShape.circle),
                                      child: const Icon(Icons.close,
                                          color: Colors.white, size: 14))))
                        ]);
                      }).toList())))
    ]);
  }

  Widget _buildSubmitSection() {
    return Column(children: [
      Container(
          width: double.infinity,
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [primaryColor, Color.fromARGB(255, 6, 94, 167)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: primaryColor.withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 4))
              ]),
          child: ElevatedButton.icon(
              icon:
                  const Icon(Icons.cloud_upload_outlined, color: Colors.white),
              label: Text('Update Listing',
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              onPressed: appStore.isLoading ? null : _updateForm,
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
                  color: primaryColor, borderRadius: BorderRadius.circular(4))),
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
                    prefixIcon:
                        Icon(Icons.location_on_outlined, color: primaryColor),
                    filled: true,
                    fillColor: primaryColor.withOpacity(0.05),
                    contentPadding: const EdgeInsets.symmetric(
                        vertical: 18, horizontal: 12),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: primaryColor, width: 2))),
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
