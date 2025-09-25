import 'dart:async';

import 'package:flutter/material.dart';
// --- FIX: Add a prefix to the geocoding import to avoid name conflicts ---
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

// --- DATA MODEL ---
// Now there is no confusion between this class and anything in the packages.
class LocationData {
  final double latitude;
  final double longitude;
  final String? address;
  final String? geoHash;

  LocationData({
    required this.latitude,
    required this.longitude,
    this.address,
    this.geoHash,
  });

  bool get isValid => latitude != 0.0 || longitude != 0.0;
}

// --- LOCATION SERVICE ---
class LocationService {
  static final Map<String, String> _reverseGeocodeCache = {};

  static Future<LocationData?> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('Location services are disabled.');
        return null;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('Location permissions are denied');
          return null;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        debugPrint('Location permissions are permanently denied');
        return null;
      }

      final Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      final String? address = await getAddressFromCoordinates(
          position.latitude, position.longitude);

      // This now correctly calls your LocationData constructor
      return LocationData(
          latitude: position.latitude,
          longitude: position.longitude,
          address: address);
    } catch (e) {
      debugPrint('Error getting current location: $e');
      return null;
    }
  }

  static Future<String?> getAddressFromCoordinates(
      double lat, double lng) async {
    final String cacheKey =
        '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
    if (_reverseGeocodeCache.containsKey(cacheKey)) {
      return _reverseGeocodeCache[cacheKey];
    }

    try {
      // --- FIX: Use the 'geocoding' prefix ---
      final List<geocoding.Placemark> placemarks = await geocoding
          .placemarkFromCoordinates(lat, lng)
          .timeout(const Duration(seconds: 7));
      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;
        final address = [
          if (placemark.name != null && placemark.name!.isNotEmpty)
            placemark.name,
          if (placemark.street != null && placemark.street!.isNotEmpty)
            placemark.street,
          if (placemark.subLocality != null &&
              placemark.subLocality!.isNotEmpty)
            placemark.subLocality,
          if (placemark.locality != null && placemark.locality!.isNotEmpty)
            placemark.locality,
          if (placemark.administrativeArea != null &&
              placemark.administrativeArea!.isNotEmpty)
            placemark.administrativeArea,
          if (placemark.postalCode != null && placemark.postalCode!.isNotEmpty)
            placemark.postalCode,
          if (placemark.country != null && placemark.country!.isNotEmpty)
            placemark.country,
        ]
            .where((component) => component != null && component.isNotEmpty)
            .toSet()
            .join(', ');

        _reverseGeocodeCache[cacheKey] = address;
        return address;
      }
    } catch (e) {
      debugPrint('Error during reverse geocoding: $e');
    }
    return 'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}';
  }
}

// --- DEBOUNCER UTILITY ---
class Debouncer {
  final int milliseconds;
  Timer? _timer;
  Debouncer({required this.milliseconds});

  void run(VoidCallback action) {
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: milliseconds), action);
  }

  void dispose() {
    _timer?.cancel();
  }
}

// --- MAIN UI SCREEN ---
class LocationPickerScreen extends StatefulWidget {
  final LocationData? initialLocation;
  final String title;

  const LocationPickerScreen({
    Key? key,
    this.initialLocation,
    this.title = 'Select Location',
  }) : super(key: key);

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  late final CameraPosition _initialCameraPosition;
  final _searchController = TextEditingController();
  final _debouncer = Debouncer(milliseconds: 700);

  GoogleMapController? _mapController;
  LatLng? _pickedLocation;
  String _pickedAddress = 'Move the map or search to select a location';
  bool _isGeocoding = false;
  MapType _currentMapType = MapType.normal;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null && widget.initialLocation!.isValid) {
      _initialCameraPosition = CameraPosition(
        target: LatLng(widget.initialLocation!.latitude,
            widget.initialLocation!.longitude),
        zoom: 16.0,
      );
      _pickedLocation = LatLng(
          widget.initialLocation!.latitude, widget.initialLocation!.longitude);
      _pickedAddress = widget.initialLocation!.address ?? 'Initial Location';
      _markers = {
        Marker(
            markerId: const MarkerId('picked_location'),
            position: _pickedLocation!)
      };
    } else {
      _initialCameraPosition =
          const CameraPosition(target: LatLng(23.0225, 72.5714), zoom: 11.5);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debouncer.dispose();
    super.dispose();
  }

  Future<void> _moveToCurrentUserLocation() async {
    setState(() => _isGeocoding = true);
    try {
      final LocationData? currentLocation =
          await LocationService.getCurrentLocation();

      if (currentLocation != null && currentLocation.isValid && mounted) {
        final newPosition =
            LatLng(currentLocation.latitude, currentLocation.longitude);
        _mapController
            ?.animateCamera(CameraUpdate.newLatLngZoom(newPosition, 16));

        setState(() {
          _pickedLocation = newPosition;
          _pickedAddress = currentLocation.address ?? 'Current Location';
          _markers = {
            Marker(
              markerId: const MarkerId('picked_location'),
              position: newPosition,
            ),
          };
        });
      }
    } catch (e) {
      debugPrint("Error in _moveToCurrentUserLocation: $e");
    } finally {
      if (mounted) {
        setState(() => _isGeocoding = false);
      }
    }
  }

  Future<void> _onCameraIdle() async {
    if (_pickedLocation == null) return;
    if (mounted) setState(() => _isGeocoding = true);
    try {
      final String? address = await LocationService.getAddressFromCoordinates(
          _pickedLocation!.latitude, _pickedLocation!.longitude);
      if (mounted) {
        setState(() => _pickedAddress = address ?? 'Could not find address');
      }
    } finally {
      if (mounted) setState(() => _isGeocoding = false);
    }
  }

  void _searchPlaces(String query) {
    _debouncer.run(() async {
      if (query.isNotEmpty) {
        try {
          // --- FIX: Use the 'geocoding' prefix ---
          List<geocoding.Location> locations =
              await geocoding.locationFromAddress(query);
          if (locations.isNotEmpty && mounted) {
            final firstResult = locations.first;
            _mapController?.animateCamera(CameraUpdate.newLatLngZoom(
                LatLng(firstResult.latitude, firstResult.longitude), 16.0));
          }
        } catch (e) {
          debugPrint("Could not find address: $e");
        }
      }
    });
  }

  void _onMapTapped(LatLng position) {
    setState(() {
      _pickedLocation = position;
      _markers = {
        Marker(markerId: const MarkerId('picked_location'), position: position)
      };
      _onCameraIdle();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          GoogleMap(
            initialCameraPosition: _initialCameraPosition,
            onMapCreated: (controller) {
              _mapController = controller;
              if (widget.initialLocation == null ||
                  !widget.initialLocation!.isValid) {
                _moveToCurrentUserLocation();
              }
            },
            onCameraMove: (position) {
              if (_markers.isNotEmpty) {
                setState(() {
                  _pickedLocation = position.target;
                  _markers = {
                    Marker(
                        markerId: const MarkerId('picked_location'),
                        position: position.target)
                  };
                });
              }
            },
            onCameraIdle: () {
              if (_markers.isNotEmpty) {
                _onCameraIdle();
              }
            },
            onTap: _onMapTapped,
            mapType: _currentMapType,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
            padding: const EdgeInsets.only(bottom: 160, top: 70),
            markers: _markers,
          ),
          if (_markers.isEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 160, top: 70),
                child: IgnorePointer(
                    child: Icon(Icons.location_pin,
                        size: 50, color: Colors.red.shade700)),
              ),
            ),
          Positioned(
            top: 10,
            left: 15,
            right: 15,
            child: Material(
              elevation: 4.0,
              borderRadius: BorderRadius.circular(30),
              child: TextField(
                controller: _searchController,
                onChanged: _searchPlaces,
                decoration: InputDecoration(
                  hintText: 'Search for a place or address...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            FocusScope.of(context).unfocus();
                          },
                        )
                      : null,
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding:
                      const EdgeInsets.symmetric(vertical: 0, horizontal: 20),
                ),
              ),
            ),
          ),
          Positioned(
            top: 70,
            right: 15,
            child: Column(
              children: [
                Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton<MapType>(
                      value: _currentMapType,
                      underline: const SizedBox(),
                      icon: const Icon(Icons.arrow_drop_down),
                      items: const [
                        DropdownMenuItem(
                          value: MapType.normal,
                          child: Row(children: [
                            Icon(Icons.map, size: 20),
                            SizedBox(width: 8),
                            Text('Normal')
                          ]),
                        ),
                        DropdownMenuItem(
                          value: MapType.satellite,
                          child: Row(children: [
                            Icon(Icons.satellite_alt, size: 20),
                            SizedBox(width: 8),
                            Text('Satellite')
                          ]),
                        ),
                        DropdownMenuItem(
                          value: MapType.hybrid,
                          child: Row(children: [
                            Icon(Icons.layers, size: 20),
                            SizedBox(width: 8),
                            Text('Hybrid')
                          ]),
                        ),
                      ],
                      onChanged: (MapType? newValue) {
                        if (newValue != null) {
                          setState(() {
                            _currentMapType = newValue;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                FloatingActionButton(
                  heroTag: 'my_location_btn',
                  mini: true,
                  backgroundColor: Colors.white,
                  onPressed: _moveToCurrentUserLocation,
                  child: const Icon(Icons.my_location),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 30),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isGeocoding ? 'Fetching address...' : _pickedAddress,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w500),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: Theme.of(context).primaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: (_pickedLocation == null || _isGeocoding)
                        ? null
                        : () {
                            // This constructor call is now unambiguous and will work correctly.
                            final result = LocationData(
                              latitude: _pickedLocation!.latitude,
                              longitude: _pickedLocation!.longitude,
                              address: _pickedAddress,
                              geoHash: widget.initialLocation?.geoHash,
                            );
                            Navigator.of(context).pop(result);
                          },
                    child: const Text('Confirm This Location'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
