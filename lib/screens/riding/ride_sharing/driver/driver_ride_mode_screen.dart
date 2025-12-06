import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

import 'package:vlx_property/network/api_ride_lift.dart' as api;

// --- UI DATA MODEL for Vehicle Information ---
class DriverVehicleInfo {
  final int vehicleId;
  final int vehicleTypeId;
  final String make;
  final String model;
  final String vehicleName;
  final String company;
  final String color;
  final String plateNo;
  final int capacity;
  final bool isActive;
  final String driverName;

  DriverVehicleInfo({
    required this.vehicleId,
    required this.vehicleTypeId,
    required this.make,
    required this.model,
    required this.vehicleName,
    required this.company,
    required this.color,
    required this.plateNo,
    required this.capacity,
    required this.isActive,
    required this.driverName,
  });
}

// Placeholder for your app's color scheme
class AppRideColors {
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFF7F9FC);
  static const Color onSurface = Color(0xFF191C1E);
  static const Color primaryColor = Color(0xFF006A60);
  static const Color onSurfaceVariant = Color(0xFF404848);
  static const Color info = Colors.blue;
  static const Color secondaryContainer = Color(0xFFCCF7EF);
  static const Color onSecondaryContainer = Color(0xFF00201D);
}

class DriverRideModeScreen extends StatefulWidget {
  const DriverRideModeScreen({super.key});

  @override
  State<DriverRideModeScreen> createState() => _DriverRideModeScreenState();
}

class _DriverRideModeScreenState extends State<DriverRideModeScreen> {
  bool _loadingPresence = true;
  bool _online = false;

  DriverVehicleInfo? _vehicleInfo;
  bool _loadingVehicleInfo = true;

  LatLng? _myLatLng;
  bool _locating = false;

  bool _loadingNearby = false;
  List<RideRequestUI> _nearby = [];

  api.RideUI? _activeRide; // still used for status changes, but not shown in card UI
  bool _busyAction = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    await _loadPresence();
    await _loadVehicleInfo();
    await _loadActiveRide();
    await _ensureLocation(silent: true);
  }

  // ---------- Vehicle Info (Dynamic from API) ----------

  Future<void> _loadVehicleInfo() async {
    setState(() => _loadingVehicleInfo = true);

    try {
      final apiInfo = await api.fetchDriverVehicleInfo();
      if (!mounted) return;

      setState(() {
        if (apiInfo == null) {
          _vehicleInfo = null;
        } else {
          _vehicleInfo = DriverVehicleInfo(
            vehicleId: apiInfo.vehicleId,
            vehicleTypeId: apiInfo.vehicleTypeId,
            make: apiInfo.make,
            model: apiInfo.model,
            vehicleName: apiInfo.vehicleName,
            company: apiInfo.company,
            color: apiInfo.color,
            plateNo: apiInfo.plateNo,
            capacity: apiInfo.capacity,
            isActive: apiInfo.isActive,
            driverName: apiInfo.driverName,
          );
        }
        _loadingVehicleInfo = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _vehicleInfo = null;
        _loadingVehicleInfo = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load vehicle info: $e')),
      );
    }
  }

  Future<void> _editVehicle() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Navigating to Edit Vehicle Screen...')),
    );
  }

  Future<void> _deleteVehicle() async {
    if (_vehicleInfo == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: const Text(
            'Are you sure you want to delete your vehicle registration? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(

            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _busyAction = true);
    // TODO: call backend delete API here.
    await Future.delayed(const Duration(milliseconds: 1000));

    if (!mounted) return;
    setState(() {
      _vehicleInfo = null;
      _busyAction = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Vehicle registration deleted successfully.')),
    );
  }

  Future<void> _registerVehicle() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Redirecting to Vehicle Registration...')),
    );
    // TODO: navigate to registration screen.
    await _loadVehicleInfo();
  }

  // ---------- Presence ----------

  Future<bool> _readIsOnline() async {
    try {
      final res = await api.driverPresenceMe();
      return res?.isOnline ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _loadPresence() async {
    setState(() => _loadingPresence = true);
    try {
      final online = await _readIsOnline();
      if (!mounted) return;
      setState(() => _online = online);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load presence: $e')),
      );
    } finally {
      if (mounted) setState(() => _loadingPresence = false);
    }
  }

  Future<void> _togglePresence(bool value) async {
    setState(() => _online = value);
    try {
      if (value) {
        final pos = await _ensureLocation();
        await _presenceSetWithRetry(true, lat: pos.latitude, lng: pos.longitude);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You're online")),
        );
      } else {
        await api.driverPresenceSet(false);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("You are offline")),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _online = !value);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to update presence: $e')));
    }
  }

  Future<void> _presenceSetWithRetry(bool online, {required double lat, required double lng}) async {
    try {
      await api.driverPresenceSet(online, lat: lat, lng: lng);
    } catch (e) {
      final fresh = await _ensureLocation(forceGps: true);
      await api.driverPresenceSet(online, lat: fresh.latitude, lng: fresh.longitude);
    }
  }

  // ---------- Active ride (logic only, no card UI) ----------

  Future<void> _loadActiveRide() async {
    try {
      final r = await api.myActiveRideAsDriver();
      if (!mounted) return;
      setState(() => _activeRide = r);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _updateRideStatus(String status) async {
    if (_activeRide == null) return;
    setState(() => _busyAction = true);
    try {
      final updated = await api.updateRideStatus(_activeRide!.id, status);
      if (!mounted) return;
      setState(() => _activeRide = updated);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Status: ${status.replaceAll('_', ' ')}')));
      if (status == 'completed' || status == 'cancelled') {
        setState(() => _activeRide = null);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed: $e')));
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  // ---------- Location ----------

  Future<LatLng> _ensureLocation({bool silent = false, bool forceGps = false}) async {
    if (_myLatLng != null && !forceGps) return _myLatLng!;
    if (!silent) setState(() => _locating = true);

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever || permission == LocationPermission.denied) {
        throw Exception('Location permission denied');
      }

      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw Exception('Location services are disabled');
      }

      Position? pos;
      if (!forceGps) {
        pos = await Geolocator.getLastKnownPosition();
      }
      pos ??= await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);

      final latLng = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return latLng;
      setState(() => _myLatLng = latLng);
      return latLng;
    } finally {
      if (!silent && mounted) setState(() => _locating = false);
    }
  }

  // ---------- Requests / Nearby ----------

  Future<void> _acceptRequest(RideRequestUI rr) async {
    setState(() => _busyAction = true);
    try {
      final ride = await api.acceptRideRequest(rr.requestId);
      if (!mounted) return;
      setState(() {
        _activeRide = ride;
        _nearby.removeWhere((e) => e.requestId == rr.requestId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request accepted. Navigate to pickup.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Accept failed: $e')));
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppRideColors.surfaceContainerLowest,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppRideColors.surface,
        foregroundColor: AppRideColors.onSurface,
        centerTitle: true,
        title: Text('Ride Mode', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () async {
              await _loadPresence();
              await _loadVehicleInfo();
              await _loadActiveRide();
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _buildDriverStatusCard(),
          const SizedBox(height: 12),
          _locationChip(),
          const SizedBox(height: 16),
          const SizedBox(height: 8),
          _nearbyList(),
        ],
      ),
    );
  }

  // Card with Presence + Vehicle details only
  Widget _buildDriverStatusCard() {
    if (_loadingVehicleInfo) {
      return const _VehicleInfoSkeleton();
    }
    if (_vehicleInfo == null) {
      return _buildNoVehicleCard();
    }

    final v = _vehicleInfo!;
    final driverName = v.driverName;

    String _vehicleTypeLabel(int id) {
      // adjust mapping as per your backend types
      switch (id) {
        case 1:
          return 'Bike';
        case 2:
          return 'Auto';
        case 3:
          return 'Car';
        default:
          return 'Type $id';
      }
    }

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Presence row
            Row(
              children: [
                Icon(
                  Icons.online_prediction_rounded,
                  size: 32,
                  color: _online ? AppRideColors.primaryColor : AppRideColors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ride Mode', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                      Text(
                        _loadingPresence ? 'Loading...' : (_online ? 'Online' : 'Offline'),
                        style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: _online,
                  onChanged: _loadingPresence ? null : _togglePresence,
                  activeColor: AppRideColors.primaryColor,
                ),
              ],
            ),
            const Divider(height: 20),

            // Vehicle info
            Text(
              "$driverName's Vehicle",
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.directions_car_rounded,
                    size: 40, color: AppRideColors.primaryColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Vehicle name + company
                      Text(
                        v.vehicleName.isNotEmpty ? v.vehicleName : '${v.make} ${v.model}',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${v.company} • ${v.make} ${v.model}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppRideColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Color: ${v.color}',
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppRideColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // chips row
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _smallChip('Plate: ${v.plateNo}'),
                _smallChip('Seats: ${v.capacity}'),
                _smallChip(_vehicleTypeLabel(v.vehicleTypeId)),
                _smallChip(v.isActive ? 'Active vehicle' : 'Inactive vehicle'),
              ],
            ),

            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // OutlinedButton.icon(
                //   onPressed: _busyAction ? null : _editVehicle,
                //   icon: const Icon(Icons.edit_rounded, size: 16),
                //   label: const Text('Edit'),
                // ),
                const SizedBox(width: 8),
                // TextButton.icon(
                //   onPressed: _busyAction ? null : _deleteVehicle,
                //   icon: const Icon(Icons.delete_forever_rounded, size: 16),
                //   label: const Text('Delete'),
                //   style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
                // ),
              ],
            ),

            const Divider(height: 20),
            Center(
              child: Text(
                _online
                    ? 'Keep Ride Mode online to receive ride requests.'
                    : 'Go online to start receiving ride requests.',
                style: GoogleFonts.poppins(
                  color: AppRideColors.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _smallChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppRideColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Text(
        text,
        style: GoogleFonts.poppins(fontSize: 12, color: AppRideColors.onSurfaceVariant),
      ),
    );
  }

  Widget _buildNoVehicleCard() {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: AppRideColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Icon(Icons.directions_car_rounded,
                size: 40, color: AppRideColors.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(
              'No Vehicle Registered',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'Please register your vehicle to start accepting rides.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _registerVehicle,
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('Register Now'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppRideColors.primaryColor,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _locationChip() {
    final ll = _myLatLng;
    return Row(
      children: [
        Icon(
          Icons.location_on_rounded,
          color: _locating ? AppRideColors.onSurfaceVariant : AppRideColors.info,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            _locating
                ? 'Getting your location…'
                : (ll == null
                ? 'Location not available'
                : 'Lat: ${ll.latitude.toStringAsFixed(5)}, Lng: ${ll.longitude.toStringAsFixed(5)}'),
            style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant),
          ),
        ),
        TextButton.icon(
          onPressed: _locating
              ? null
              : () async {
            try {
              await _ensureLocation();
              if (_online) {
                final llNow = _myLatLng!;
                await _presenceSetWithRetry(
                  true,
                  lat: llNow.latitude,
                  lng: llNow.longitude,
                );
              }
            } catch (e) {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Location error: $e')),
              );
            }
          },
          icon: const Icon(Icons.my_location_rounded, size: 18),
          label: const Text('Update'),
        )
      ],
    );
  }

  Widget _nearbyList() {
    if (!_online) {
      return _hintBox("Go online to receive nearby requests.");
    }
    if (_loadingNearby) {
      return const _RequestsSkeleton();
    }
    if (_nearby.isEmpty) {
      return _hintBox("No nearby requests at the moment. Please keep Ride Mode online.");
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _nearby.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _RequestCard(
        item: _nearby[i],
        onAccept: _busyAction ? null : () => _acceptRequest(_nearby[i]),
      ),
    );
  }

  Widget _hintBox(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppRideColors.surface,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant)),
    );
  }
}

// -------------------- REQUEST CARD --------------------

class _RequestCard extends StatelessWidget {
  final RideRequestUI item;
  final VoidCallback? onAccept;
  const _RequestCard({required this.item, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: [Color(0xFF43A047), Color(0xFF26A69A)]),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person_pin_circle_rounded, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${item.pickupName ?? 'Pickup'} → ${item.dropName ?? 'Drop'}',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, color: AppRideColors.onSurface),
                  ),
                ),
                Text('₹${item.estimatedFare.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.schedule_rounded,
                    size: 16, color: AppRideColors.onSurfaceVariant),
                const SizedBox(width: 6),
                Text(item.whenLabel,
                    style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant)),
                const Spacer(),
                Icon(Icons.place_rounded,
                    size: 16, color: AppRideColors.onSurfaceVariant),
                const SizedBox(width: 6),
                Text('${item.distanceKm.toStringAsFixed(1)} km away',
                    style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _tinyChip(Icons.event_seat_rounded, '${item.seats} pax'),
                const SizedBox(width: 6),
                _tinyChip(Icons.category_rounded, item.type ?? 'Ride'),
                const Spacer(),
                ElevatedButton.icon(
                  onPressed: onAccept,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: Text('Accept',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppRideColors.primaryColor,
                    foregroundColor: Colors.white,
                    padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _tinyChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppRideColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppRideColors.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(text, style: GoogleFonts.poppins(fontSize: 12)),
        ],
      ),
    );
  }
}

// -------------------- SKELETONS --------------------

class _RequestsSkeleton extends StatelessWidget {
  const _RequestsSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(4, (i) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          height: 90,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(16),
          ),
        );
      }),
    );
  }
}

class _VehicleInfoSkeleton extends StatelessWidget {
  const _VehicleInfoSkeleton();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 250,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }
}

// -------------------- LOCAL UI MAPPER FOR REQUESTS --------------------

class RideRequestUI {
  final int requestId;
  final double pickupLat;
  final double pickupLng;
  final double dropLat;
  final double dropLng;
  final String? pickupName;
  final String? dropName;
  final DateTime requestedAt;
  final int seats;
  final double estimatedFare;
  final double distanceKm;
  final String? type;

  RideRequestUI({
    required this.requestId,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropLat,
    required this.dropLng,
    required this.requestedAt,
    required this.seats,
    required this.estimatedFare,
    required this.distanceKm,
    this.pickupName,
    this.dropName,
    this.type,
  });

  String get whenLabel {
    final d = DateTime.now().difference(requestedAt);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} hr ago';
    return '${d.inDays} d ago';
  }

  static RideRequestUI fromMap(Map<String, dynamic> m) {
    double _d(dynamic v) {
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is String) return double.tryParse(v) ?? 0.0;
      return 0.0;
    }

    int _i(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      if (v is double) return v.toInt();
      return 0;
    }

    final pickLat = _d(m['pickup_lat']);
    final pickLng = _d(m['pickup_lng']);
    final dropLat = _d(m['drop_lat']);
    final dropLng = _d(m['drop_lng']);

    final driverLat = _d(m['driver_lat']);
    final driverLng = _d(m['driver_lng']);
    final hasServerDriver = !(driverLat == 0.0 && driverLng == 0.0);
    final distance = hasServerDriver
        ? _haversineKm(driverLat, driverLng, pickLat, pickLng)
        : _haversineKm(pickLat, pickLng, dropLat, dropLng) / 3;

    final estRaw = _d(m['estimated_fare']);
    final est = (estRaw == 0.0)
        ? ((45 + 14 * distance).clamp(60, 600) as num).toDouble()
        : estRaw;

    DateTime reqAt;
    final r = m['requested_at'];
    if (r is String) {
      reqAt = DateTime.tryParse(r) ?? DateTime.now();
    } else {
      reqAt = DateTime.now();
    }

    return RideRequestUI(
      requestId: _i(m['id']),
      pickupLat: pickLat,
      pickupLng: pickLng,
      dropLat: dropLat,
      dropLng: dropLng,
      requestedAt: reqAt,
      seats: _i(m['seats'] ?? 1),
      estimatedFare: est,
      distanceKm: distance,
      pickupName: (m['pickup_name'] as String?)?.trim(),
      dropName: (m['drop_name'] as String?)?.trim(),
      type: (m['type'] as String?)?.trim(),
    );
  }

  static double _haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const R = 6371.0;
    final dLat = _deg2rad(lat2 - lat1);
    final dLon = _deg2rad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_deg2rad(lat1)) *
            math.cos(_deg2rad(lat2)) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return R * c;
  }

  static double _deg2rad(double d) => d * math.pi / 180.0;
}
