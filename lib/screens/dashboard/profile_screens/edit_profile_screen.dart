// lib/screens/settings/edit_profile_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_mobx/flutter_mobx.dart'; // Import MobX
import 'package:file_picker/file_picker.dart';
import 'package:cross_file/cross_file.dart'; // Provides the XFile class
import 'package:nb_utils/nb_utils.dart';
import 'package:path_provider/path_provider.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/network/rest_api.dart'; // For global appStore
import 'package:path/path.dart' as p;

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;

  File? _pickedImageFile;

  @override
  void initState() {
    super.initState();
    // Pre-fill the text fields with data from the global AppStore
    _nameController = TextEditingController(text: appStore.name);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    // 1. Pick a single image file using file_picker
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    // 2. Check if the user actually picked a file
    if (result != null && result.files.single.path != null) {
      final String originalPath = result.files.single.path!;

      // 3. Define a path for the compressed image in the app's temporary directory
      final tempDir = await getTemporaryDirectory();
      final targetPath = p.join(tempDir.path, "${DateTime.now().millisecondsSinceEpoch}_compressed.jpg");

      // 4. Compress the image (This replaces imageQuality: 60)
      final XFile? compressedXFile = await FlutterImageCompress.compressAndGetFile(
        originalPath,
        targetPath,
        quality: 60, // Here is your 60% quality setting
      );

      // 5. Update the state with the NEW compressed file
      if (compressedXFile != null) {
        setState(() {
          _pickedImageFile = File(compressedXFile.path);
        });
      }
    } else {
      // User canceled the picker
      log('User canceled picking an image.');
    }
  }

  void _saveProfile() async {
    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();
      appStore.setLoading(true);

      try {
        final updatedCustomer = await updateProfile(
          name: _nameController.text.trim(),
          profileImage: _pickedImageFile,
        );

        // Update the global store with the new data from the server
        await appStore.setName(updatedCustomer.username.validate());
        // Also update profile picture URL if your app uses it elsewhere
        // await appStore.setProfilePictureUrl(updatedCustomer.profilePictureUrl.validate());

        if (mounted) {
          toast('Profile updated successfully!', bgColor: Colors.green);
          Navigator.of(context).pop();
        }
      } catch (e) {
        if (mounted) {
          toast('Error: ${e.toString()}', bgColor: Colors.red);
        }
      } finally {
        if (mounted) {
          appStore.setLoading(false);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Define the primary color for reuse
    final primaryColor = Theme.of(context).primaryColor;

    return Observer(builder: (_) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Edit Profile'),
          centerTitle: true,
        ),
        body: Stack(
          children: [
            Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    _buildProfileAvatar(primaryColor),
                    const SizedBox(height: 30),
                    _buildTextField(
                      controller: _nameController,
                      label: 'Full Name',
                      icon: Icons.person_outline,
                      validator: (value) => (value?.isEmpty ?? true)
                          ? 'Please enter your name'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      // Use data from the global store
                      initialValue: appStore.email,
                      label: 'Email Address',
                      icon: Icons.email_outlined,
                      enabled: false,
                    ),
                    const SizedBox(height: 16),
                    _buildTextField(
                      // Use data from the global store
                      initialValue: appStore.number,
                      label: 'Phone Number',
                      icon: Icons.phone_outlined,
                      enabled: false,
                    ),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: appStore.isLoading ? null : _saveProfile,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Save Changes'),
                    ),
                  ],
                ),
              ),
            ),
            // Show a loading overlay when the API call is in progress
            if (appStore.isLoading)
              Container(
                color: Colors.black.withOpacity(0.5),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      );
    });
  }

  Widget _buildProfileAvatar(Color primaryColor) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 60,
          backgroundColor: primaryColor.withOpacity(0.1),
          backgroundImage:
              _pickedImageFile != null ? FileImage(_pickedImageFile!) : null,
          // You could also show the user's existing network image from the store here
          // backgroundImage: _pickedImageFile != null
          //     ? FileImage(_pickedImageFile!)
          //     : (appStore.profilePictureUrl.isNotEmpty
          //         ? NetworkImage(appStore.profilePictureUrl)
          //         : null) as ImageProvider?,
          child: _pickedImageFile == null
              ? Icon(Icons.person_outline, size: 60, color: primaryColor)
              : null,
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: GestureDetector(
            onTap: _pickImage,
            child: CircleAvatar(
              radius: 20,
              backgroundColor: primaryColor,
              child: const Icon(Icons.edit, color: Colors.white, size: 20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    TextEditingController? controller,
    String? initialValue,
    required String label,
    required IconData icon,
    bool enabled = true,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      enabled: enabled,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
      ),
      validator: validator,
    );
  }
}
