import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../network/rest_api.dart';
import '../../ride_dashboard_screen.dart';

// Google Places
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/place_type.dart';
import 'package:google_places_flutter/model/prediction.dart';
import '../../../../utils/configs.dart'; // GOOGLE_PLACES_API_KEY

class CreateLiftScreen extends StatefulWidget {
  const CreateLiftScreen({super.key});

  @override
  State<CreateLiftScreen> createState() => _CreateLiftScreenState();
}

class _CreateLiftScreenState extends State<CreateLiftScreen> {
  final _formKey = GlobalKey<FormState>();

  // Core fields
  final _ownerNameController = TextEditingController();
  final _startController = TextEditingController();
  final _endController = TextEditingController();
  final _priceController = TextEditingController(text: '350');
  final _vehicleCompanyController = TextEditingController();
  final _vehicleNoController = TextEditingController();
  final _addressController = TextEditingController();
  final _mobileController = TextEditingController();

  // Focus
  final _startFocus = FocusNode();
  final _endFocus = FocusNode();
  final _priceFocus = FocusNode();
  final _vehicleCompanyFocus = FocusNode();
  final _vehicleNoFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _mobileFocus = FocusNode();
  final _ownerFocus = FocusNode();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _submitting = false;

  // Start/End coords
  double? _startLat, _startLng, _endLat, _endLng;
  String? _startCity, _endCity;

  // Up to 3 intermediate stops
  final List<_StopModel> _stops = [];

  @override
  void initState() {
    super.initState();

    _startController.addListener(() {
      final txt = _startController.text.trim();
      if (txt.isEmpty || txt != (_startCity ?? '')) {
        _startLat = null;
        _startLng = null;
      }
    });

    _endController.addListener(() {
      final txt = _endController.text.trim();
      if (txt.isEmpty || txt != (_endCity ?? '')) {
        _endLat = null;
        _endLng = null;
      }
    });
  }

  @override
  void dispose() {
    _ownerNameController.dispose();
    _startController.dispose();
    _endController.dispose();
    _priceController.dispose();
    _vehicleCompanyController.dispose();
    _vehicleNoController.dispose();
    _addressController.dispose();
    _mobileController.dispose();

    _startFocus.dispose();
    _endFocus.dispose();
    _priceFocus.dispose();
    _vehicleCompanyFocus.dispose();
    _vehicleNoFocus.dispose();
    _addressFocus.dispose();
    _mobileFocus.dispose();
    _ownerFocus.dispose();

    for (final s in _stops) {
      s.controller.dispose();
      s.focus.dispose();
    }
    super.dispose();
  }

  // ---------- Utils ----------
  double? _asD(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  String _predictionCity(Prediction p) {
    final desc = p.description ?? '';
    if (desc.contains(',')) return desc.split(',').first.trim();
    return p.structuredFormatting?.mainText ?? desc;
  }

  void _unfocusAll() => FocusScope.of(context).unfocus();

  // ---------- UI ----------
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _unfocusAll,
      child: Scaffold(
        resizeToAvoidBottomInset: true,
        backgroundColor: AppRideColors.surfaceContainerLowest,
        appBar: AppBar(
          backgroundColor: AppRideColors.surface,
          foregroundColor: AppRideColors.onSurface,
          centerTitle: true,
          elevation: 0,
          title: Text('Create a Lift', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _header(),
            const SizedBox(height: 24),
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                children: [
                  _buildInput(
                    controller: _ownerNameController,
                    focusNode: _ownerFocus,
                    nextFocus: _startFocus,
                    label: "Driver Name",
                    icon: Icons.person_rounded,
                    hint: "Vehicle owner / driver full name",
                  ),
                  const SizedBox(height: 14),

                  // START
                  GooglePlaceAutoCompleteTextField(
                    textEditingController: _startController,
                    googleAPIKey: GOOGLE_PLACES_API_KEY,
                    debounceTime: 300,
                    countries: const ['in'],
                    placeType: PlaceType.cities,
                    isLatLngRequired: true,
                    inputDecoration: InputDecoration(
                      labelText: "Starting Point",
                      hintText: "Search city",
                      prefixIcon: const Icon(Icons.location_on_outlined, color: AppRideColors.primaryColor),
                      suffixIcon: (_startController.text.isEmpty)
                          ? null
                          : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _startController.clear();
                          _startCity = null;
                          _startLat = null;
                          _startLng = null;
                          setState(() {});
                        },
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    focusNode: _startFocus,
                    getPlaceDetailWithLatLng: (Prediction p) {
                      final lat = _asD(p.lat), lng = _asD(p.lng);
                      if (lat != null && lng != null) {
                        _startLat = lat;
                        _startLng = lng;
                      }
                    },
                    itemClick: (Prediction p) {
                      final city = _predictionCity(p);
                      _startCity = city;
                      _startController.text = city;
                      _startController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _startController.text.length),
                      );
                      final lat = _asD(p.lat), lng = _asD(p.lng);
                      if (lat != null && lng != null) {
                        _startLat = lat;
                        _startLng = lng;
                      }
                      setState(() {});
                      _startFocus.unfocus();
                      _endFocus.requestFocus();
                    },
                    validator: (String? v, BuildContext _) {
                      if (v == null || v.trim().isEmpty) return 'Please select Starting Point';
                      if (_startLat == null || _startLng == null) return 'Pick a valid city from suggestions';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  // Stops
                  _stopsHeader(),
                  const SizedBox(height: 8),
                  ..._stops.asMap().entries.map((entry) {
                    final index = entry.key;
                    final stop = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _stopAutoComplete(stop, index),
                    );
                  }),
                  _addStopButton(),
                  const SizedBox(height: 14),

                  // END
                  GooglePlaceAutoCompleteTextField(
                    textEditingController: _endController,
                    googleAPIKey: GOOGLE_PLACES_API_KEY,
                    debounceTime: 300,
                    countries: const ['in'],
                    placeType: PlaceType.cities,
                    isLatLngRequired: true,
                    inputDecoration: InputDecoration(
                      labelText: "Ending Point",
                      hintText: "Search city",
                      prefixIcon: const Icon(Icons.flag_rounded, color: AppRideColors.primaryColor),
                      suffixIcon: (_endController.text.isEmpty)
                          ? null
                          : IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () {
                          _endController.clear();
                          _endCity = null;
                          _endLat = null;
                          _endLng = null;
                          setState(() {});
                        },
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    focusNode: _endFocus,
                    getPlaceDetailWithLatLng: (Prediction p) {
                      final lat = _asD(p.lat), lng = _asD(p.lng);
                      if (lat != null && lng != null) {
                        _endLat = lat;
                        _endLng = lng;
                      }
                    },
                    itemClick: (Prediction p) {
                      final city = _predictionCity(p);
                      _endCity = city;
                      _endController.text = city;
                      _endController.selection = TextSelection.fromPosition(
                        TextPosition(offset: _endController.text.length),
                      );
                      final lat = _asD(p.lat), lng = _asD(p.lng);
                      if (lat != null && lng != null) {
                        _endLat = lat;
                        _endLng = lng;
                      }
                      setState(() {});
                      _endFocus.unfocus();
                      _priceFocus.requestFocus();
                    },
                    validator: (String? v, BuildContext _) {
                      if (v == null || v.trim().isEmpty) return 'Please select Ending Point';
                      if (_endLat == null || _endLng == null) return 'Pick a valid city from suggestions';
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),

                  _buildDatePicker(),
                  const SizedBox(height: 14),
                  _buildTimePicker(),
                  const SizedBox(height: 14),

                  _buildInput(
                    controller: _priceController,
                    focusNode: _priceFocus,
                    nextFocus: _vehicleCompanyFocus,
                    label: "Price per Seat (₹)",
                    icon: Icons.currency_rupee_rounded,
                    hint: "Set a reasonable fare",
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}(\.\d{0,2})?$'))],
                  ),
                  const SizedBox(height: 14),

                  _buildInput(
                    controller: _vehicleCompanyController,
                    focusNode: _vehicleCompanyFocus,
                    nextFocus: _vehicleNoFocus,
                    label: "Vehicle Company",
                    icon: Icons.directions_car_filled_rounded,
                    hint: "e.g., Maruti Suzuki",
                  ),
                  const SizedBox(height: 14),

                  _buildInput(
                    controller: _vehicleNoController,
                    focusNode: _vehicleNoFocus,
                    nextFocus: _addressFocus,
                    label: "Vehicle Number",
                    icon: Icons.confirmation_number_rounded,
                    hint: "e.g., GJ-01-AB-1234",
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[-A-Za-z0-9 ]')),
                      LengthLimitingTextInputFormatter(13),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _buildInput(
                    controller: _addressController,
                    focusNode: _addressFocus,
                    nextFocus: _mobileFocus,
                    label: "Address",
                    icon: Icons.home_rounded,
                    hint: "Pickup address or meeting point",
                    maxLines: 2,
                  ),
                  const SizedBox(height: 14),

                  _buildInput(
                    controller: _mobileController,
                    focusNode: _mobileFocus,
                    label: "Mobile Number",
                    icon: Icons.phone_rounded,
                    hint: "10-digit mobile no",
                    keyboardType: TextInputType.phone,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                    customValidator: (v) {
                      final m = v?.trim() ?? '';
                      if (m.length != 10) return 'Enter a valid 10-digit Mobile Number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF7E57C2),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _submitting ? null : _submitForm,
                      icon: _submitting
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        _submitting ? "Creating..." : "Create Lift",
                        style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Header
  Widget _header() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF7E57C2), Color(0xFF5E35B1)]),
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.add_road_rounded, color: Colors.white, size: 38),
          const SizedBox(height: 10),
          Text("Plan your inter-city journey",
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text("Share your ride and earn on your route",
              style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.9))),
        ],
      ),
    );
  }

  // Reusable text input
  Widget _buildInput({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    bool requiredField = true,
    String? Function(String?)? customValidator,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      maxLines: maxLines,
      textInputAction: nextFocus != null ? TextInputAction.next : TextInputAction.done,
      onFieldSubmitted: (_) {
        if (nextFocus != null) FocusScope.of(context).requestFocus(nextFocus);
      },
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: (v) {
        if (customValidator != null) return customValidator(v);
        if (!requiredField) return null;
        return (v == null || v.trim().isEmpty) ? 'Please enter $label' : null;
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: AppRideColors.primaryColor),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  // Date / Time pickers
  Widget _buildDatePicker() {
    final label = _selectedDate == null ? "Select date" : DateFormat('EEE, d MMM yyyy').format(_selectedDate!);
    return InkWell(
      onTap: _selectDate,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: "Date",
          prefixIcon: const Icon(Icons.calendar_today_rounded, color: AppRideColors.primaryColor),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: _selectedDate == null ? AppRideColors.onSurfaceVariant : AppRideColors.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildTimePicker() {
    final label = _selectedTime == null ? "Select time" : _selectedTime!.format(context);
    return InkWell(
      onTap: _selectTime,
      borderRadius: BorderRadius.circular(14),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: "Time",
          prefixIcon: const Icon(Icons.access_time_rounded, color: AppRideColors.primaryColor),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        ),
        child: Text(
          label,
          style: GoogleFonts.poppins(
            color: _selectedTime == null ? AppRideColors.onSurfaceVariant : AppRideColors.onSurface,
          ),
        ),
      ),
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1),
    );
    if (date == null) return;
    // We only care about the date part, so we create a new DateTime at midnight
    // to avoid any timezone or time-of-day confusion from the picker.
    setState(() => _selectedDate = DateTime(date.year, date.month, date.day));
  }

  Future<void> _selectTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    if (time == null) return;
    setState(() => _selectedTime = time);
  }

  String _fmtPlaceLabel(String city, double lat, double lng) =>
      "$city (${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)})";

  // ---------- Stops UI ----------
  Widget _stopsHeader() {
    return Row(
      children: [
        Icon(Icons.alt_route_rounded, color: AppRideColors.primaryColor),
        const SizedBox(width: 8),
        Text('Intermediate Stops (max 3)',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: AppRideColors.onSurface)),
      ],
    );
  }

  Widget _addStopButton() {
    final canAdd = _stops.length < 3;
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: canAdd
            ? () {
          setState(() => _stops.add(_StopModel(TextEditingController(), FocusNode())));
        }
            : null,
        icon: const Icon(Icons.add_location_alt_rounded),
        label: const Text('Add Stop'),
      ),
    );
  }

  Widget _stopAutoComplete(_StopModel stop, int index) {
    return Stack(
      children: [
        GooglePlaceAutoCompleteTextField(
          textEditingController: stop.controller,
          googleAPIKey: GOOGLE_PLACES_API_KEY,
          debounceTime: 300,
          countries: const ['in'],
          placeType: PlaceType.cities,
          isLatLngRequired: true,
          focusNode: stop.focus,
          inputDecoration: InputDecoration(
            labelText: "Stop ${index + 1}",
            hintText: "Search city",
            prefixIcon: const Icon(Icons.stop_circle_outlined, color: AppRideColors.primaryColor),
            suffixIcon: (stop.controller.text.isEmpty)
                ? null
                : IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: () {
                stop.controller.clear();
                stop.city = null;
                stop.lat = null;
                stop.lng = null;
                setState(() {});
              },
            ),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          getPlaceDetailWithLatLng: (Prediction p) {
            final lat = _asD(p.lat), lng = _asD(p.lng);
            if (lat != null && lng != null) {
              stop.lat = lat;
              stop.lng = lng;
            }
          },
          itemClick: (Prediction p) {
            final city = _predictionCity(p);
            stop.city = city;
            stop.controller.text = city;
            stop.controller.selection = TextSelection.fromPosition(
              TextPosition(offset: stop.controller.text.length),
            );
            final lat = _asD(p.lat), lng = _asD(p.lng);
            if (lat != null && lng != null) {
              stop.lat = lat;
              stop.lng = lng;
            }
            setState(() {});
            // Move focus to next field if exists
            if (index + 1 < _stops.length) {
              _stops[index + 1].focus.requestFocus();
            } else {
              _endFocus.requestFocus();
            }
          },
          validator: (String? v, BuildContext _) {
            // Stops are optional. If the field is empty → OK.
            if (v == null || v.trim().isEmpty) return null;
            // If user typed text, ensure coords exist (chosen suggestion).
            if (stop.lat == null || stop.lng == null) return 'Pick a valid city from suggestions';
            return null;
          },
        ),
        Positioned(
          right: 6,
          top: 6,
          child: IconButton(
            tooltip: 'Remove',
            onPressed: () {
              setState(() {
                stop.controller.dispose();
                stop.focus.dispose();
                _stops.removeAt(index);
              });
            },
            icon: const Icon(Icons.close_rounded, size: 20, color: Colors.black54),
            splashRadius: 18,
          ),
        ),
      ],
    );
  }

  // ---------- Validation ----------
  String? _validateInputs() {
    if (_ownerNameController.text.trim().isEmpty) return 'Please enter Driver Name';
    if (_startCity == null || _startLat == null || _startLng == null) {
      return 'Please select a valid Starting Point (choose from suggestions)';
    }
    if (_endCity == null || _endLat == null || _endLng == null) {
      return 'Please select a valid Ending Point (choose from suggestions)';
    }
    if (_selectedDate == null) return 'Please select a Date';
    if (_selectedTime == null) return 'Please select a Time';

    final price = double.tryParse(_priceController.text.trim());
    if (price == null || price <= 0) return 'Enter a valid price per seat';

    if (_vehicleCompanyController.text.trim().isEmpty) return 'Please enter Vehicle Company';
    if (_vehicleNoController.text.trim().isEmpty) return 'Please enter Vehicle Number';
    if (_addressController.text.trim().isEmpty) return 'Please enter Address';

    final mobile = _mobileController.text.trim();
    if (mobile.length != 10) return 'Enter a valid 10-digit Mobile Number';

    for (final s in _stops) {
      if (s.controller.text.trim().isNotEmpty) {
        if (s.lat == null || s.lng == null) {
          return 'One or more stops are not selected from suggestions';
        }
      }
    }
    return null;
  }

  // ---------- Submit ----------
  Future<void> _submitForm() async {
    _unfocusAll();

    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all details correctly.")));
      return;
    }

    final err = _validateInputs();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      return;
    }

    // --- FIX: Correctly combine the selected date and time ---
    // The showDatePicker provides a DateTime object at midnight (e.g., 2023-10-27 00:00:00).
    // The showTimePicker provides a TimeOfDay object (e.g., 14:30).
    // We create a NEW DateTime object by taking the date parts from the first
    // and the time parts from the second.
    final date = _selectedDate!;
    final time = _selectedTime!;
    final localDateTime = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );

    // Convert the combined local DateTime to a UTC ISO 8601 string for the backend.
    final dtUtc = localDateTime.toUtc().toIso8601String();

    // Build stops array (only filled ones)
    final stops = _stops
        .where((s) => (s.city?.trim().isNotEmpty ?? false) && s.lat != null && s.lng != null)
        .map((s) => {
      'city': s.city,
      'lat': s.lat,
      'lng': s.lng,
    })
        .toList();

    // Pack ride meta (including stops) into notes for now
    final rideMeta = {
      'driver_name': _ownerNameController.text.trim(),
      'vehicle_company': _vehicleCompanyController.text.trim(),
      'vehicle_no': _vehicleNoController.text.trim(),
      'address': _addressController.text.trim(),
      'mobile': _mobileController.text.trim(),
      'start_label': _startCity == null || _startLat == null || _startLng == null
          ? null
          : _fmtPlaceLabel(_startCity!, _startLat!, _startLng!),
      'end_label': _endCity == null || _endLat == null || _endLng == null
          ? null
          : _fmtPlaceLabel(_endCity!, _endLat!, _endLng!),
      'stops': stops,
    };

    setState(() => _submitting = true);
    try {
      await liftCreateOffer(
        startLat: _startLat!,
        startLng: _startLng!,
        startCity: _startCity,
        endLat: _endLat!,
        endLng: _endLng!,
        endCity: _endCity,
        departureTimeIso: dtUtc,
        seatsTotal: 1,
        pricePerSeat: double.parse(_priceController.text.trim()),
        notes: "[RIDE_DETAILS] ${jsonEncode(rideMeta)}",
        vehicleId: null,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lift created successfully!")));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Failed to create lift: $e")));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}

// Simple holder for each stop
class _StopModel {
  final TextEditingController controller;
  final FocusNode focus;
  String? city;
  double? lat;
  double? lng;

  _StopModel(this.controller, this.focus);
}

// Colors placeholder (remove if you already have this)
class AppRideColors {
  static const surfaceContainerLowest = Color(0xFFF5F5F5);
  static const surface = Colors.white;
  static const onSurface = Colors.black87;
  static const onSurfaceVariant = Colors.black54;
  static const primaryColor = Color(0xFF7E57C2);
}