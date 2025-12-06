import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_places_flutter/model/place_type.dart';
import 'package:intl/intl.dart';

import '../../../../network/rest_api.dart';
import '../../ride_dashboard_screen.dart';
import '../ride_history_screen.dart';
import 'package:vlx_property/network/api_ride_lift.dart' as api;

// google_places_flutter
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import '../../../../utils/configs.dart'; // GOOGLE_PLACES_API_KEY

class FindLiftScreen extends StatefulWidget {
  const FindLiftScreen({super.key});

  @override
  State<FindLiftScreen> createState() => _FindLiftScreenState();
}

class _FindLiftScreenState extends State<FindLiftScreen> {
  final _formKey = GlobalKey<FormState>();

  // Text controllers
  final TextEditingController _fromCtrl = TextEditingController();
  final TextEditingController _toCtrl = TextEditingController();
  final TextEditingController _mobileCtrl = TextEditingController();

  // Focus nodes
  final FocusNode _fromFocus = FocusNode();
  final FocusNode _toFocus = FocusNode();
  final FocusNode _mobileFocus = FocusNode();

  // Coords sent to backend
  double? _fromLat, _fromLng, _toLat, _toLng;
  String? _fromCity, _toCity;

  // Filters
  DateTime? _date;
  TimeOfDay? _time; // optional pickup time (HH:mm)

  // State for submit + matches
  bool _submitting = false;
  bool _loadingMatches = false;
  List<api.LiftOffer> _results = [];
  String? _error;

  // State for "my passenger requests" list
  List<PassengerRequest> _myRequests = [];
  bool _loadingMyRequests = false;
  String? _myRequestsError;

  @override
  void initState() {
    super.initState();

    // Clear coords if user edits city text after picking
    _fromCtrl.addListener(() {
      final txt = _fromCtrl.text.trim();
      if (txt.isEmpty || txt != (_fromCity ?? '')) {
        _fromLat = null;
        _fromLng = null;
      }
      setState(() {}); // refresh clear icon
    });
    _toCtrl.addListener(() {
      final txt = _toCtrl.text.trim();
      if (txt.isEmpty || txt != (_toCity ?? '')) {
        _toLat = null;
        _toLng = null;
      }
      setState(() {});
    });

    // Load logged-in user's passenger requests
    _loadMyRequests();
  }

  @override
  void dispose() {
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _mobileCtrl.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    _mobileFocus.dispose();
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

  // Validators with BuildContext-aware signatures (for GooglePlace widget)
  String? _validateFrom(String? v, BuildContext ctx) {
    if (v == null || v.trim().isEmpty) return 'Required';
    if (_fromLat == null || _fromLng == null) return 'Pick a valid city from suggestions';
    return null;
  }

  String? _validateTo(String? v, BuildContext ctx) {
    if (v == null || v.trim().isEmpty) return 'Required';
    if (_toLat == null || _toLng == null) return 'Pick a valid city from suggestions';
    return null;
  }

  String? _validateMobile(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Enter mobile no';
    if (s.length != 10 || int.tryParse(s) == null) return 'Enter 10-digit mobile no';
    return null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 1),
      initialDate: _date ?? now,
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _time = picked);
  }

  String? _formatPickupTime(TimeOfDay? t) {
    if (t == null) return null;
    final hh = t.hour.toString().padLeft(2, '0');
    final mm = t.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  void _unfocusAll() => FocusScope.of(context).unfocus();

  // ---------- Load my passenger requests ----------
  Future<void> _loadMyRequests() async {
    setState(() {
      _loadingMyRequests = true;
      _myRequestsError = null;
    });

    try {
      final list = await fetchMyPassengerRequests();
      if (!mounted) return;
      setState(() {
        _myRequests = list;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _myRequestsError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() => _loadingMyRequests = false);
      }
    }
  }

  // ---------- Submit passenger request ----------
  Future<void> _submitPassengerRequest() async {
    _unfocusAll();

    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_fromLat == null || _fromLng == null || _toLat == null || _toLng == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick both cities from suggestions.')),
      );
      return;
    }

    setState(() {
      _submitting = true;
      _loadingMatches = true;
      _error = null;
      _results = [];
    });

    try {
      final String? dateIso =
      _date == null ? null : DateFormat('yyyy-MM-dd').format(_date!);
      final String? pickupTime = _formatPickupTime(_time);

      // Call the API to create passenger request (namespaced)
      await createPassengerRequest(
        mobile: _mobileCtrl.text.trim(),
        startLat: _fromLat!,
        startLng: _fromLng!,
        startCity: _fromCity,
        endLat: _toLat!,
        endLng: _toLng!,
        endCity: _toCity,
        desiredDate: dateIso, // 'YYYY-MM-DD' or null
        desiredTime: pickupTime, // 'HH:mm' or null
      );

      // Optional: wait a bit for UX
      await Future.delayed(const Duration(seconds: 1));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request sent successfully!')),
      );

      // Refresh "My Requests" list so new one appears
      _loadMyRequests();

      // Give the SnackBar a moment to appear before popping (if you want to pop)
      // await Future.delayed(const Duration(milliseconds: 300));
      // if (mounted) Navigator.pop(context, true);

    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send request: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _submitting = false;
          _loadingMatches = false;
        });
      }
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final matchedCount = _results.length;

    return GestureDetector(
      onTap: _unfocusAll,
      child: Scaffold(
        backgroundColor: AppRideColors.surfaceContainerLowest,
        appBar: AppBar(
          backgroundColor: AppRideColors.surface,
          foregroundColor: AppRideColors.onSurface,
          elevation: 0,
          centerTitle: true,
          title: Text(
            'Find a Lift',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            _searchForm(),
            const SizedBox(height: 16),

            // --- Section for immediate search results (if any) ---
            if (!_loadingMatches && matchedCount > 0)
              _matchedBanner(
                context: context,
                count: matchedCount,
                onTapHistory: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RideHistoryScreen()),
                  );
                },
              ),

            if (_loadingMatches || _results.isNotEmpty || _error != null) ...[
              const SizedBox(height: 16),
              _resultsHeader(),
              const SizedBox(height: 12),
              _buildResults(),
            ],

            // ---------- My Requests Section ----------
            const SizedBox(height: 24),
            _myRequestsHeader(),
            const SizedBox(height: 12),
            _buildMyRequests(),
          ],
        ),
      ),
    );
  }

  Widget _matchedBanner({
    required BuildContext context,
    required int count,
    required VoidCallback onTapHistory,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppRideColors.successContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppRideColors.success.withOpacity(0.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppRideColors.success),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count matching offer${count == 1 ? "" : "s"} found',
              style: GoogleFonts.poppins(
                color: AppRideColors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: onTapHistory,
            child: Text(
              'View History',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchForm() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            children: [
              // STARTING POINT
              GooglePlaceAutoCompleteTextField(
                focusNode: _fromFocus,
                textEditingController: _fromCtrl,
                googleAPIKey: GOOGLE_PLACES_API_KEY,
                debounceTime: 300,
                countries: const ['in'],
                placeType: PlaceType.cities,
                isLatLngRequired: true,
                textInputAction: TextInputAction.next,
                inputDecoration: InputDecoration(
                  labelText: 'Starting point',
                  prefixIcon: const Icon(Icons.my_location_rounded,
                      color: AppRideColors.primaryColor),
                  suffixIcon: (_fromCtrl.text.isEmpty)
                      ? null
                      : IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _fromCtrl.clear();
                      _fromCity = null;
                      _fromLat = null;
                      _fromLng = null;
                      setState(() {});
                    },
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                getPlaceDetailWithLatLng: (Prediction p) {
                  final lat = _asD(p.lat);
                  final lng = _asD(p.lng);
                  if (lat != null && lng != null) {
                    _fromLat = lat;
                    _fromLng = lng;
                  }
                },
                itemClick: (Prediction p) {
                  final city = _predictionCity(p);
                  _fromCity = city;
                  _fromCtrl.text = city;
                  _fromCtrl.selection = TextSelection.fromPosition(
                    TextPosition(offset: _fromCtrl.text.length),
                  );
                  final lat = _asD(p.lat);
                  final lng = _asD(p.lng);
                  if (lat != null && lng != null) {
                    _fromLat = lat;
                    _fromLng = lng;
                  }
                  setState(() {});
                  _fromFocus.unfocus();
                  _toFocus.requestFocus();
                },
                validator: _validateFrom,
                isCrossBtnShown: true,
                showError: true,
              ),
              const SizedBox(height: 12),

              // ENDING POINT
              GooglePlaceAutoCompleteTextField(
                focusNode: _toFocus,
                textEditingController: _toCtrl,
                googleAPIKey: GOOGLE_PLACES_API_KEY,
                debounceTime: 300,
                countries: const ['in'],
                placeType: PlaceType.cities,
                isLatLngRequired: true,
                textInputAction: TextInputAction.next,
                inputDecoration: InputDecoration(
                  labelText: 'Ending point',
                  prefixIcon: const Icon(Icons.flag_rounded,
                      color: AppRideColors.primaryColor),
                  suffixIcon: (_toCtrl.text.isEmpty)
                      ? null
                      : IconButton(
                    icon: const Icon(Icons.clear_rounded),
                    onPressed: () {
                      _toCtrl.clear();
                      _toCity = null;
                      _toLat = null;
                      _toLng = null;
                      setState(() {});
                    },
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                getPlaceDetailWithLatLng: (Prediction p) {
                  final lat = _asD(p.lat);
                  final lng = _asD(p.lng);
                  if (lat != null && lng != null) {
                    _toLat = lat;
                    _toLng = lng;
                  }
                },
                itemClick: (Prediction p) {
                  final city = _predictionCity(p);
                  _toCity = city;
                  _toCtrl.text = city;
                  _toCtrl.selection = TextSelection.fromPosition(
                    TextPosition(offset: _toCtrl.text.length),
                  );
                  final lat = _asD(p.lat);
                  final lng = _asD(p.lng);
                  if (lat != null && lng != null) {
                    _toLat = lat;
                    _toLng = lng;
                  }
                  setState(() {});
                  _toFocus.unfocus();
                  _mobileFocus.requestFocus();
                },
                validator: _validateTo,
                isCrossBtnShown: true,
                showError: true,
              ),

              const SizedBox(height: 12),

              // DATE (optional)
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Date (optional)',
                    prefixIcon: const Icon(Icons.calendar_today_rounded,
                        color: AppRideColors.primaryColor),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  child: Text(
                    _date == null
                        ? 'Pick a date'
                        : DateFormat('EEE, d MMM yyyy').format(_date!),
                    style: GoogleFonts.poppins(
                      color: _date == null
                          ? AppRideColors.onSurfaceVariant
                          : AppRideColors.onSurface,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // TIME (optional)
              InkWell(
                onTap: _pickTime,
                borderRadius: BorderRadius.circular(14),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Pickup time (optional)',
                    prefixIcon: const Icon(Icons.access_time_rounded,
                        color: AppRideColors.primaryColor),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  child: Text(
                    _time == null ? 'Pick a time' : _time!.format(context),
                    style: GoogleFonts.poppins(
                      color: _time == null
                          ? AppRideColors.onSurfaceVariant
                          : AppRideColors.onSurface,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // MOBILE NO (required)
              TextFormField(
                controller: _mobileCtrl,
                focusNode: _mobileFocus,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  labelText: 'Mobile no',
                  prefixIcon: const Icon(Icons.phone_rounded,
                      color: AppRideColors.primaryColor),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                validator: _validateMobile,
              ),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submitPassengerRequest,
                  icon: _submitting
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _submitting ? 'Submitting...' : 'Submit Request',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppRideColors.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Search Results Section ----------
  Widget _resultsHeader() {
    return Row(
      children: [
        Icon(Icons.hail_rounded, color: AppRideColors.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          'Matching Lifts Found',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const Spacer(),
        if (!_loadingMatches && _results.isNotEmpty)
          Text(
            '${_results.length} found',
            style:
            GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
          ),
      ],
    );
  }

  Widget _buildResults() {
    if (_error != null) return _hint('Error: $_error');
    if (_loadingMatches) return const _ResultSkeleton();
    if (_results.isEmpty) {
      return const SizedBox.shrink();
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _LiftCard(
        offer: _results[i],
        onView: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Offer #${_results[i].id}')),
          );
        },
      ),
    );
  }

  // ---------- My Requests Section ----------
  Widget _myRequestsHeader() {
    return Row(
      children: [
        Icon(Icons.list_alt_rounded, color: AppRideColors.onSurfaceVariant),
        const SizedBox(width: 8),
        Text(
          'My Lift Requests',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
        ),
        const Spacer(),
        if (!_loadingMyRequests && _myRequests.isNotEmpty)
          Text(
            '${_myRequests.length}',
            style:
            GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
          ),
      ],
    );
  }

  Widget _buildMyRequests() {
    if (_loadingMyRequests) {
      return const _ResultSkeleton(); // reuse same skeleton; you can make a smaller one if you want
    }
    if (_myRequestsError != null) {
      return _hint('Failed to load your requests:\n$_myRequestsError');
    }
    if (_myRequests.isEmpty) {
      return _hint('You haven\'t made any lift requests yet.');
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _myRequests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _PassengerRequestCard(request: _myRequests[i]),
    );
  }

  Widget _hint(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppRideColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: AppRideColors.onSurfaceVariant,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

// ---------- Result Card (no booking button) ----------
class _LiftCard extends StatelessWidget {
  final api.LiftOffer offer;
  final VoidCallback? onView;
  const _LiftCard({required this.offer, this.onView});

  Widget _buildInfo(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppRideColors.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(
          text,
          style: GoogleFonts.poppins(
            color: AppRideColors.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = offer.departureTime.year == now.year &&
        offer.departureTime.month == now.month &&
        offer.departureTime.day == now.day;
    final dateStr =
    isToday ? 'Today' : DateFormat('EEE, d MMM').format(offer.departureTime);
    final timeStr = DateFormat.jm().format(offer.departureTime);

    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Route & Price
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppRideColors.primaryColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.directions_car_rounded,
                      color: AppRideColors.primaryColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${offer.startCity ?? 'Start'} → ${offer.endCity ?? 'End'}',
                    style: GoogleFonts.poppins(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppRideColors.onSurface,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${offer.pricePerSeat.toStringAsFixed(0)}',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppRideColors.primaryColor,
                      ),
                    ),
                    Text(
                      'per seat',
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: AppRideColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, thickness: 1),
            const SizedBox(height: 12),

            // Date & Time & Seats
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildInfo(Icons.calendar_today_rounded, dateStr),
                _buildInfo(Icons.schedule_rounded, timeStr),
                _buildInfo(Icons.event_seat_rounded, '${offer.seatsLeft} left'),
              ],
            ),

            if (offer.driverName != null || offer.vehicleLabel != null) ...[
              const SizedBox(height: 16),
              const Divider(height: 1, thickness: 1),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: AppRideColors.surface,
                          child: Icon(Icons.person_outline_rounded,
                              color: AppRideColors.onSurfaceVariant),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                offer.driverName ?? 'Driver',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                              if (offer.vehicleLabel?.isNotEmpty == true)
                                Text(
                                  offer.vehicleLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    color: AppRideColors.onSurfaceVariant,
                                    fontSize: 13,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton.icon(
                    onPressed: onView,
                    icon: const Icon(Icons.visibility_rounded),
                    label: Text(
                      'View',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppRideColors.primaryColor,
                      side: BorderSide(
                        color: AppRideColors.primaryColor.withOpacity(0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// --- Loading Skeleton ---
class _ResultSkeleton extends StatelessWidget {
  const _ResultSkeleton();

  Widget _placeholder({double? width, double height = 16, double radius = 8}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(3, (i) {
        return Card(
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(radius: 18, backgroundColor: Colors.grey.shade300),
                    const SizedBox(width: 12),
                    Expanded(child: _placeholder(height: 20)),
                    const SizedBox(width: 24),
                    _placeholder(width: 50, height: 24),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, thickness: 1),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _placeholder(width: 80),
                    _placeholder(width: 70),
                    _placeholder(width: 90),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, thickness: 1),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                              radius: 20, backgroundColor: Colors.grey.shade300),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _placeholder(width: 120, height: 14),
                              const SizedBox(height: 6),
                              _placeholder(width: 90, height: 12),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _placeholder(width: 80, height: 36, radius: 20),
                  ],
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

// ---- Card for displaying a user's passenger request ----
class _PassengerRequestCard extends StatelessWidget {
  final PassengerRequest request;
  const _PassengerRequestCard({required this.request});

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'open':
      case 'searching':
        return Colors.orange.shade700;
      case 'matched':
        return Colors.blue.shade700;
      case 'completed':
        return AppRideColors.success;
      case 'cancelled':
        return Colors.red.shade700;
      default:
        return AppRideColors.onSurfaceVariant;
    }
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'open':
        return 'Searching';
      case 'matched':
        return 'Matched';
      default:
        return status.isNotEmpty
            ? status[0].toUpperCase() + status.substring(1)
            : status;
    }
  }

  Widget _metaRow(IconData icon, String title, String value, {bool muted = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppRideColors.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: AppRideColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: muted ? AppRideColors.onSurfaceVariant : AppRideColors.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatTimeFromString(String raw) {
    // raw expected like 'HH:mm', 'HH:mm:ss' or possibly 'T...'
    final s = raw.trim();
    if (s.isEmpty) return 'Not set';
    try {
      // remove any date/time separators if present (e.g. "2025-11-18T18:30:00Z")
      final afterT = s.contains('T') ? s.split('T').last : s;
      final withoutZ = afterT.split('Z').first;
      final parts = withoutZ.split(':');
      final hh = parts.isNotEmpty ? parts[0].padLeft(2, '0') : '00';
      final mm = parts.length >= 2 ? parts[1].padLeft(2, '0') : '00';
      return '$hh:$mm';
    } catch (_) {
      return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(request.status);
    final statusText = _statusLabel(request.status);

    // Desired date string
    final String desiredDateStr = request.desiredDate != null
        ? DateFormat('EEE, d MMM yyyy').format(request.desiredDate!)
        : 'Not set';

    // Desired time string (request.desiredTime is stored as String? in your model)
    String desiredTimeStr = 'Not set';
    if (request.desiredTime != null && request.desiredTime!.trim().isNotEmpty) {
      desiredTimeStr = _formatTimeFromString(request.desiredTime!);
    } else if (request.desiredDate != null) {
      // fallback: if date contains a time component (rare), show that
      try {
        desiredTimeStr = DateFormat('HH:mm').format(request.desiredDate!);
      } catch (_) {
        // ignore and keep 'Not set'
      }
    }

    // Requested at (created at)
    final String requestedLabel = request.requestedAt != null
        ? DateFormat('EEE, d MMM yyyy • HH:mm').format(request.requestedAt!)
        : '—';

    final routeText = '${request.startCity ?? 'Start'} → ${request.endCity ?? 'End'}';

    return Card(
      elevation: 3,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Left accent
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            child: Container(
              width: 6,
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.15),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(14),
                  bottomLeft: Radius.circular(14),
                ),
              ),
            ),
          ),

          // Card content with padding to account for left accent
          Padding(
            padding: const EdgeInsets.fromLTRB(16 + 6, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top row: route + status chip
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            routeText,
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppRideColors.onSurface,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Icon(Icons.person_outline, size: 14, color: AppRideColors.onSurfaceVariant),
                              const SizedBox(width: 6),
                              Text(
                                'Mobile: ${request.mobile}',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: AppRideColors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 8),
                    // Status chip
                    Container(
                      decoration: BoxDecoration(
                        color: statusColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: statusColor.withOpacity(0.18),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: Text(
                        statusText,
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                Divider(color: Colors.grey.shade200, height: 1, thickness: 1),
                const SizedBox(height: 12),

                // Desired (date + time) — emphasized card-like row
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppRideColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Desired travel',
                        style: GoogleFonts.poppins(
                          fontSize: 11,
                          color: AppRideColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today_outlined, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            desiredDateStr,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 18),
                          const Icon(Icons.access_time, size: 16),
                          const SizedBox(width: 8),
                          Text(
                            desiredTimeStr,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                // Requested at row
                _metaRow(Icons.schedule, 'Requested', requestedLabel, muted: true),

                const SizedBox(height: 10),
                // ID + small note
                Row(
                  children: [
                    Text(
                      '#${request.id}',
                      style: GoogleFonts.poppins(
                        color: AppRideColors.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        request.status.toLowerCase() == 'open'
                            ? 'Waiting for matches'
                            : request.status.toLowerCase() == 'matched'
                            ? 'Matches available'
                            : '',
                        style: GoogleFonts.poppins(
                          color: AppRideColors.onSurfaceVariant,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


// ---- Minimal color set (remove if already defined globally) ----
class AppRideColors {
  static const surfaceContainerLowest = Color(0xFFF5F5F5);
  static const surface = Colors.white;
  static const onSurface = Colors.black87;
  static const onSurfaceVariant = Colors.black54;
  static const primaryColor = Color(0xFF7E57C2);

  static const success = Color(0xFF2E7D32);
  static const successContainer = Color(0xFFE8F5E9);
}
