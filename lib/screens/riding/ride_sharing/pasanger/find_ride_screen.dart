import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';

// ✅ add these — same helpers you already use across the app
import 'package:vlx_property/network/network_utils.dart'; // makeAuthenticatedRequest / handleResponse

// --- Temporary Data & Styling ---

class AppRideColors {
  static const Color primary = Color(0xFF00A795);
  static const Color onPrimary = Colors.white;
  static const Color surface = Colors.white;
  static const Color onSurface = Color(0xFF1C1C1E);
  static const Color surfaceContainerLowest = Color(0xFFF3F4F6);
  static const Color onSurfaceVariant = Color(0xFF636366);
  static const Color outline = Color(0xFFE5E5EA);
}

class _DriverPin {
  final int id;
  final String name;
  final String vehicleModel;
  final String vehicleType;
  final String numberPlate;
  final double rating;
  final double distanceKm;
  final int estPrice;
  final int perKmRate;
  final String phone;
  final LatLng location;
  final String avatarUrl;

  const _DriverPin({
    required this.id,
    required this.name,
    required this.vehicleModel,
    required this.vehicleType,
    required this.numberPlate,
    required this.rating,
    required this.distanceKm,
    required this.estPrice,
    required this.perKmRate,
    required this.phone,
    required this.location,
    required this.avatarUrl,
  });
}

// --- Main Screen Widget ---

class FindRideScreen extends StatefulWidget {
  const FindRideScreen({super.key});

  @override
  State<FindRideScreen> createState() => _FindRideScreenState();
}

class _FindRideScreenState extends State<FindRideScreen> {
  final Completer<GoogleMapController> _mapController = Completer();
  final ValueNotifier<int?> _selectedIndex = ValueNotifier<int?>(null);

  bool _mapReady = false;
  bool _loading = true;

  LatLng? _me;
  static const LatLng _fallback = LatLng(12.9716, 77.5946);

  String _currentVehicleType = "All";
  double _radiusKm = 3;
  List<_DriverPin> _allDrivers = [];
  List<_DriverPin> _filteredDrivers = [];

  Set<Marker> get _markers {
    final markers = <Marker>{};
    if (_me != null) {
      markers.add(Marker(
        markerId: const MarkerId('me'),
        position: _me!,
        infoWindow: const InfoWindow(title: 'You are here'),
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ));
    }

    for (final driver in _filteredDrivers) {
      final isSelected = _selectedIndex.value == driver.id;
      markers.add(Marker(
        markerId: MarkerId('driver_${driver.id}'),
        position: driver.location,
        infoWindow: InfoWindow(
          title: driver.name,
          snippet: '${driver.vehicleModel} - ${driver.numberPlate}',
        ),
        onTap: () => _onMarkerTap(driver.id),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          isSelected ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueAzure,
        ),
      ));
    }
    return markers;
  }

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  @override
  void dispose() {
    _selectedIndex.dispose();
    super.dispose();
  }

  // ---------- Location & Data Fetching ----------

  Future<void> _initLocation() async {
    setState(() => _loading = true);
    LatLng current;
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        current = _fallback;
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          current = _fallback;
        } else {
          final pos = await Geolocator.getCurrentPosition();
          current = LatLng(pos.latitude, pos.longitude);
        }
      }
    } catch (e) {
      current = _fallback;
    }

    if (!mounted) return;
    setState(() => _me = current);

    if (_mapController.isCompleted) {
      final controller = await _mapController.future;
      controller.animateCamera(CameraUpdate.newLatLngZoom(current, 15));
    }
    await _fetchDrivers(); // ✅ real API now
  }

  Future<void> _fetchDrivers() async {
    setState(() {
      _loading = true;
      _selectedIndex.value = null;
    });

    final center = _me ?? _fallback;

    try {
      _allDrivers = await _driversNearby(center: center, radiusKm: _radiusKm);
      _applyFilters();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load drivers: $e')),
      );
      _allDrivers = [];
      _applyFilters();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredDrivers = _allDrivers.where((driver) {
        if (_currentVehicleType == 'All') return true;
        return driver.vehicleType.toLowerCase() == _currentVehicleType.toLowerCase();
      }).toList();
      // Deselect if the selected driver is filtered out
      if (_selectedIndex.value != null &&
          !_filteredDrivers.any((d) => d.id == _selectedIndex.value)) {
        _selectedIndex.value = null;
      }
    });
  }

  // ---------- REAL API: /api/drivers/nearby ----------

  Future<List<_DriverPin>> _driversNearby({
    required LatLng center,
    required double radiusKm,
  }) async {
    // Build query string for your Laravel endpoint
    final query =
        'drivers/nearby?lat=${center.latitude}&lng=${center.longitude}&radius_km=${radiusKm.toStringAsFixed(2)}';

    final resp = await makeAuthenticatedRequest(query);
    final json = await handleResponse(resp);

    final List list;
    if (json is List) {
      list = json;
    } else if (json is Map && json['data'] is List) {
      list = json['data'];
    } else {
      list = const [];
    }

    double _asDouble(dynamic v) {
      if (v == null) return 0.0;
      if (v is num) return v.toDouble();
      return double.tryParse(v.toString()) ?? 0.0;
    }

    int _asInt(dynamic v) {
      if (v == null) return 0;
      if (v is num) return v.toInt();
      return int.tryParse(v.toString()) ?? 0;
    }

    String _asString(dynamic v, {String fallback = ''}) {
      if (v == null) return fallback;
      final s = v.toString().trim();
      return s.isEmpty ? fallback : s;
    }

    String _normalizeType(String raw) {
      final r = raw.toLowerCase();
      if (r.contains('suv')) return 'SUV';
      if (r.contains('sedan')) return 'Sedan';
      if (r.contains('auto') || r.contains('rick')) return 'Auto';
      if (r.contains('hatch')) return 'Hatchback';
      return raw;
    }

    return list.map<_DriverPin>((m0) {
      final m = (m0 as Map).cast<String, dynamic>();

      final id = _asInt(m['id'] ?? m['driver_id']);
      final name = _asString(m['name'] ?? m['driver_name'], fallback: 'Driver');
      final vModel = _asString(m['vehicle_model'] ?? m['vehicle_name'], fallback: '—');
      final vType = _normalizeType(_asString(m['vehicle_type'] ?? '', fallback: 'Sedan'));
      final plate = _asString(m['plate_no'] ?? m['number_plate'], fallback: '—');
      final rating = _asDouble(m['rating'] ?? 4.6);
      final distKm = _asDouble(m['distance_km']);
      final perKm = _asInt(m['rate_per_km'] ?? m['per_km_rate']);
      final phone = _asString(m['phone'] ?? m['mobile'] ?? m['mobile_no'], fallback: '');
      final lat = _asDouble(m['lat'] ?? m['latitude']);
      final lng = _asDouble(m['lng'] ?? m['longitude']);
      final avatar = _asString(m['avatar_url'] ?? m['profile_picture'] ?? '');

      final estPrice = (distKm * (perKm <= 0 ? 12 : perKm)).round();

      return _DriverPin(
        id: id,
        name: name,
        vehicleModel: vModel,
        vehicleType: vType,
        numberPlate: plate,
        rating: rating,
        distanceKm: distKm,
        estPrice: estPrice,
        perKmRate: perKm <= 0 ? 12 : perKm,
        phone: phone,
        location: LatLng(lat, lng),
        avatarUrl: avatar.isNotEmpty ? avatar : 'https://i.pravatar.cc/150?u=$id',
      );
    }).toList();
  }

  // ---------- UI Builder Methods ----------

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final mapHeight = h * 0.35;
    final center = _me ?? _fallback;

    return Scaffold(
      backgroundColor: AppRideColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppRideColors.surface,
        foregroundColor: AppRideColors.onSurface,
        centerTitle: true,
        elevation: 0.5,
        scrolledUnderElevation: 1,
        title: Text("Find a Ride", style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location_rounded),
            tooltip: 'My Location',
            onPressed: _initLocation,
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: mapHeight,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(target: center, zoom: 14.5),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  mapToolbarEnabled: false,
                  markers: _markers,
                  onMapCreated: (controller) async {
                    if (!_mapController.isCompleted) _mapController.complete(controller);
                    await Future.delayed(const Duration(milliseconds: 200));
                    if (mounted) setState(() => _mapReady = true);
                  },
                ),
                if (!_mapReady || _loading)
                  Positioned.fill(child: Container(color: Colors.white.withOpacity(0.7))),
              ],
            ),
          ),
          _buildControls(),
          Expanded(child: _buildDriverList()),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: AppRideColors.surface,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Nearby Rides', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600)),
              _RideTypeFilter(
                initialType: _currentVehicleType,
                onChanged: (type) {
                  setState(() => _currentVehicleType = type);
                  _applyFilters();
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Search Radius: ${_radiusKm.toStringAsFixed(0)} km',
              style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant)),
          Slider(
            value: _radiusKm,
            min: 1,
            max: 20,
            divisions: 19,
            label: '${_radiusKm.round()} km',
            activeColor: AppRideColors.primary,
            onChanged: (val) => setState(() => _radiusKm = val),
            onChangeEnd: (val) => _fetchDrivers(), // ✅ refetch with new radius
          ),
        ],
      ),
    );
  }

  Widget _buildDriverList() {
    return ValueListenableBuilder<int?>(
      valueListenable: _selectedIndex,
      builder: (_, selectedId, __) {
        if (_loading) {
          return const Center(child: CircularProgressIndicator(color: AppRideColors.primary));
        }
        if (_filteredDrivers.isEmpty) {
          return const Center(
              child: Text(
                'No drivers found in this area.\nTry increasing the radius.',
                textAlign: TextAlign.center,
              ));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _filteredDrivers.length,
          itemBuilder: (_, i) {
            final driver = _filteredDrivers[i];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: _ExpansionDriverCard(
                key: ValueKey(driver.id), // Important for stateful widgets in a list
                driver: driver,
                isInitiallyExpanded: selectedId == driver.id,
                onCall: () => _callNumber(driver.phone),
                onExpansionChanged: (isExpanding) {
                  if (isExpanding) {
                    _onCardTap(driver.id);
                  } else {
                    if (_selectedIndex.value == driver.id) {
                      _selectedIndex.value = null;
                    }
                  }
                },
              ),
            );
          },
        );
      },
    );
  }

  // ---------- Interactions & Navigation ----------

  Future<void> _onCardTap(int id) async {
    _selectedIndex.value = id;
    final driver = _allDrivers.firstWhere((d) => d.id == id);
    final c = await _mapController.future;
    await c.animateCamera(CameraUpdate.newLatLngZoom(driver.location, 16));
  }

  Future<void> _onMarkerTap(int id) async {
    _selectedIndex.value = id;
  }

  Future<void> _callNumber(String phone) async {
    final uri = Uri.parse("tel:$phone");
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Cannot start call")));
      }
    }
  }
}

// ---------- Helper Widgets ----------

class _RideTypeFilter extends StatefulWidget {
  final String initialType;
  final ValueChanged<String> onChanged;
  const _RideTypeFilter({required this.initialType, required this.onChanged});

  @override
  State<_RideTypeFilter> createState() => _RideTypeFilterState();
}

class _RideTypeFilterState extends State<_RideTypeFilter> {
  late String _type;
  final types = const ["All", "Sedan", "SUV", "Auto"];

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppRideColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppRideColors.outline),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _type,
          isDense: true,
          style: GoogleFonts.poppins(color: AppRideColors.onSurface),
          items: types.map((t) => DropdownMenuItem<String>(value: t, child: Text(t))).toList(),
          onChanged: (v) {
            if (v == null) return;
            setState(() => _type = v);
            widget.onChanged.call(v);
          },
        ),
      ),
    );
  }
}

class _ExpansionDriverCard extends StatelessWidget {
  final _DriverPin driver;
  final bool isInitiallyExpanded;
  final VoidCallback onCall;
  final ValueChanged<bool> onExpansionChanged;

  const _ExpansionDriverCard({
    super.key,
    required this.driver,
    this.isInitiallyExpanded = false,
    required this.onCall,
    required this.onExpansionChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          onExpansionChanged: onExpansionChanged,
          initiallyExpanded: isInitiallyExpanded,
          backgroundColor: AppRideColors.surface,
          collapsedBackgroundColor: AppRideColors.surface,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundImage: NetworkImage(driver.avatarUrl),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  driver.name,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 16, color: AppRideColors.onSurface),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          trailing: Text(
            '₹${driver.perKmRate}/Km',
            style: GoogleFonts.poppins(color: AppRideColors.primary, fontWeight: FontWeight.bold, fontSize: 18),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1, thickness: 1, color: AppRideColors.outline),
                  _SectionHeader(title: 'VEHICLE DETAILS'),
                  _DetailRow(icon: Icons.directions_car, title: 'Vehicle:', value: '${driver.vehicleModel} (${driver.vehicleType})'),
                  _DetailRow(icon: Icons.numbers, title: 'Plate No.:', value: driver.numberPlate),
                  _SectionHeader(title: 'RIDE DETAILS'),
                  _DetailRow(icon: Icons.social_distance_rounded, title: 'Distance:', value: '${driver.distanceKm.toStringAsFixed(1)} km'),
                  _DetailRow(
                    icon: Icons.phone_iphone,
                    title: 'Mobile No.:',
                    value: driver.phone,
                    trailing: SizedBox(
                      height: 32,
                      width: 32,
                      child: IconButton(
                        onPressed: onCall,
                        icon: const Icon(Icons.call_rounded, size: 18),
                        style: IconButton.styleFrom(
                          backgroundColor: AppRideColors.primary.withOpacity(0.1),
                          foregroundColor: AppRideColors.primary,
                        ),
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
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16.0, bottom: 8.0, left: 4),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          color: AppRideColors.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Widget? trailing;
  const _DetailRow({required this.icon, required this.title, required this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppRideColors.onSurfaceVariant),
          const SizedBox(width: 16),
          Text(title, style: GoogleFonts.poppins(fontWeight: FontWeight.w500)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
