// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:vlx_property/screens/dashboard/pages/requests_screen.dart';
// import 'package:vlx_property/utils/enums.dart';
// import 'package:vlx_property/utils/location_picker_screen.dart';
//
// class EditRentalRequestScreen extends StatefulWidget {
//   final RequestItem requestItem;
//   const EditRentalRequestScreen({super.key, required this.requestItem});
//
//   @override
//   State<EditRentalRequestScreen> createState() =>
//       _EditRentalRequestScreenState();
// }
//
// class _EditRentalRequestScreenState extends State<EditRentalRequestScreen> {
//   final _formKey = GlobalKey<FormState>();
//
//   LocationData? _selectedLocation;
//   late PropertyType _propertyType;
//
//   // Specific fields
//   final _reasonToStayController = TextEditingController();
//   final _numPersonsController = TextEditingController();
//   final _purposeController = TextEditingController();
//
//   // Common fields
//   final _nameController = TextEditingController();
//   final _addressController = TextEditingController();
//   final _casteController = TextEditingController();
//   final _religionController = TextEditingController();
//   final _nationalityController = TextEditingController();
//   final _mobileController = TextEditingController();
//
//   @override
//   void initState() {
//     super.initState();
//     final item = widget.requestItem;
//
//     _selectedLocation = item.locationData;
//     _propertyType = item.propertyType ?? PropertyType.residential;
//
//     _reasonToStayController.text = item.reasonToStay ?? '';
//     _numPersonsController.text = item.numPersons ?? '';
//     _purposeController.text = item.rentalPurpose ?? '';
//
//     _nameController.text = item.name ?? '';
//     _addressController.text = item.currentAddress ?? '';
//     _casteController.text = item.caste ?? '';
//     _religionController.text = item.religion ?? '';
//     _nationalityController.text = item.nationality ?? '';
//     _mobileController.text = item.mobile ?? '';
//   }
//
//   @override
//   void dispose() {
//     _reasonToStayController.dispose();
//     _numPersonsController.dispose();
//     _purposeController.dispose();
//     _nameController.dispose();
//     _addressController.dispose();
//     _casteController.dispose();
//     _religionController.dispose();
//     _nationalityController.dispose();
//     _mobileController.dispose();
//     super.dispose();
//   }
//
//   Future<void> _pickLocation() async {
//     final result = await Navigator.of(context).push<LocationData>(
//       MaterialPageRoute(builder: (ctx) => const LocationPickerScreen()),
//     );
//     if (result != null) {
//       setState(() => _selectedLocation = result);
//     }
//   }
//
//   void _updateForm() {
//     if (_formKey.currentState!.validate()) {
//       if (_selectedLocation == null) {
//         ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//             content: Text('Please select your desired rental location.')));
//         return;
//       }
//       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
//           content: Text('Your Rental Request has been Updated!')));
//       // In a real app, you would send this updated data to your backend
//       Navigator.of(context).pop();
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     bool isCommercial = _propertyType == PropertyType.commercial;
//     String title = isCommercial
//         ? 'Edit Commercial Rental Request'
//         : 'Edit Residential Rental Request';
//
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         title: Text(title,
//             style: GoogleFonts.poppins(
//                 color: Colors.black, fontWeight: FontWeight.bold)),
//         centerTitle: true,
//         backgroundColor: Colors.white,
//         elevation: 0.5,
//         iconTheme: const IconThemeData(color: Colors.black),
//       ),
//       body: Form(
//         key: _formKey,
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.all(20.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               _buildSectionTitle('Rental Requirements'),
//               _buildLocationPicker(),
//               if (isCommercial)
//                 _buildTextField(
//                     _purposeController,
//                     'Purpose / Reason for Renting',
//                     Icons.business_center_outlined,
//                     maxLines: 3)
//               else ...[
//                 _buildTextField(_reasonToStayController, 'Reason to Stay',
//                     Icons.question_answer_outlined,
//                     maxLines: 3),
//                 _buildTextField(_numPersonsController, 'Number of Persons',
//                     Icons.groups_outlined,
//                     keyboardType: TextInputType.number),
//               ],
//               const Divider(height: 40, thickness: 1),
//               _buildSectionTitle('Your Personal Details'),
//               _buildTextField(
//                   _nameController, 'Full Name', Icons.person_outline),
//               _buildTextField(_addressController, 'Current Address',
//                   Icons.home_work_outlined),
//               _buildTextField(
//                   _casteController, 'Caste', Icons.group_work_outlined),
//               _buildTextField(
//                   _religionController, 'Religion', Icons.mosque_outlined),
//               _buildTextField(
//                   _nationalityController, 'Nationality', Icons.flag_outlined),
//               _buildTextField(
//                   _mobileController, 'Mobile Number', Icons.phone_outlined,
//                   keyboardType: TextInputType.phone),
//               const Divider(height: 40, thickness: 1),
//               _buildSubmitSection(),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSubmitSection() {
//     return Column(
//       children: [
//         Container(
//           padding: const EdgeInsets.all(12),
//           decoration: BoxDecoration(
//               color: Colors.blue.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(12)),
//           child: Row(
//             children: [
//               const Icon(Icons.info_outline, color: Colors.blue),
//               const SizedBox(width: 10),
//               Expanded(
//                   child: Text(
//                       'Note: Platform fees may be applicable upon deal confirmation.',
//                       style: GoogleFonts.poppins(fontSize: 13))),
//             ],
//           ),
//         ),
//         const SizedBox(height: 24),
//         SizedBox(
//           width: double.infinity,
//           child: ElevatedButton.icon(
//             icon: const Icon(Icons.send_rounded),
//             label: Text('Update Request', style: GoogleFonts.poppins()),
//             onPressed: _updateForm,
//             style: ElevatedButton.styleFrom(
//               padding: const EdgeInsets.symmetric(vertical: 16),
//               backgroundColor: Colors.blue,
//               foregroundColor: Colors.white,
//               shape: RoundedRectangleBorder(
//                   borderRadius: BorderRadius.circular(12)),
//             ),
//           ),
//         ),
//       ],
//     );
//   }
//
//   Widget _buildSectionTitle(String title) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 12.0),
//       child: Text(title,
//           style:
//               GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
//     );
//   }
//
//   Widget _buildLocationPicker() {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 8.0),
//       child: InkWell(
//         onTap: _pickLocation,
//         borderRadius: BorderRadius.circular(12),
//         child: InputDecorator(
//           decoration: InputDecoration(
//             labelText: 'Desired Location',
//             prefixIcon: const Icon(Icons.location_on_outlined),
//             border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
//           ),
//           child: Text(
//             _selectedLocation?.address ?? 'Tap to select from map',
//             style: GoogleFonts.poppins(
//                 color: _selectedLocation == null
//                     ? Colors.grey.shade600
//                     : Colors.black87,
//                 fontSize: 16),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildTextField(
//       TextEditingController controller, String label, IconData icon,
//       {int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 8.0),
//       child: TextFormField(
//         controller: controller,
//         keyboardType: keyboardType,
//         maxLines: maxLines,
//         style: GoogleFonts.poppins(),
//         decoration: InputDecoration(
//           labelText: label,
//           prefixIcon: Icon(icon),
//           border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
//         ),
//         validator: (value) =>
//             (value == null || value.isEmpty) ? 'Please enter $label' : null,
//       ),
//     );
//   }
// }
