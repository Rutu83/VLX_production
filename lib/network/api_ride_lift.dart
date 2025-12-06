// lib/network/api_ride_lift.dart
// Helpers for Ride (in-city) & Lift (inter-city) flows.
// Uses your existing makeAuthenticatedRequest / handleResponse utilities.

import 'dart:async';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/network/network_utils.dart';

/// ------------ MODELS ------------

class PresenceMe {
  final bool isOnline;

  /// Optional fields (back-compat): present if backend returns registration info here.
  final bool? isRegisteredOpt;
  final bool? isVerifiedOpt;

  PresenceMe(this.isOnline, {this.isRegisteredOpt, this.isVerifiedOpt});

  factory PresenceMe.fromJson(dynamic json) {
    // Accept {is_online: ...} or {data:{is_online: ...}}
    Map root;
    if (json is Map && json['data'] is Map) {
      root = json['data'] as Map;
    } else {
      root = (json as Map?) ?? {};
    }
    final v = root['is_online'];
    final online = v == true || v == 1 || v == '1';

    // Soft-read optional registration flags if backend embeds them
    bool? _b(dynamic x) {
      if (x == null) return null;
      if (x is bool) return x;
      if (x is num) return x != 0;
      if (x is String) return x == '1' || x.toLowerCase() == 'true';
      return null;
    }

    return PresenceMe(
      online,
      isRegisteredOpt: _b(root['is_registered']),
      isVerifiedOpt: _b(root['is_verified']),
    );
  }
}

class RideUI {
  final int id;
  final String status; // accepted, arriving, in_progress, completed, cancelled
  final String? pickupName;
  final String? dropName;
  final double? fare;

  RideUI({
    required this.id,
    required this.status,
    this.pickupName,
    this.dropName,
    this.fare,
  });

  factory RideUI.fromMap(Map<String, dynamic> m) {
    double? _d(dynamic v) {
      if (v == null) return null;
      if (v is double) return v;
      if (v is int) return v.toDouble();
      if (v is String) return double.tryParse(v);
      return null;
    }

    int _i(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      if (v is double) return v.toInt();
      return 0;
    }

    return RideUI(
      id: _i(m['id']),
      status: (m['status'] as String?)?.trim() ?? 'accepted',
      pickupName: (m['pickup_name'] as String?)?.trim(),
      dropName: (m['drop_name'] as String?)?.trim(),
      fare: _d(m['fare_amount']),
    );
  }
}

class LiftOffer {
  final int id;
  final String? driverName;
  final String? vehicleLabel; // optional, if backend returns vehicle meta
  final double startLat;
  final double startLng;
  final double endLat;
  final double endLng;
  final String? startCity;
  final String? endCity;
  final DateTime departureTime;
  final int seatsTotal;
  final int seatsLeft;
  final double pricePerSeat;
  final String? notes;

  LiftOffer({
    required this.id,
    required this.startLat,
    required this.startLng,
    required this.endLat,
    required this.endLng,
    required this.departureTime,
    required this.seatsTotal,
    required this.seatsLeft,
    required this.pricePerSeat,
    this.driverName,
    this.vehicleLabel,
    this.startCity,
    this.endCity,
    this.notes,
  });

  factory LiftOffer.fromMap(Map<String, dynamic> m) {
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

    final dtStr = (m['departure_time'] ?? m['departure_at'])?.toString();
    final dt = DateTime.tryParse(dtStr ?? '') ?? DateTime.now();

    return LiftOffer(
      id: _i(m['id']),
      driverName: (m['driver_name'] ?? m['driver'])?.toString(),
      vehicleLabel: (m['vehicle_label'] ?? m['vehicle'])?.toString(),
      startLat: _d(m['start_lat']),
      startLng: _d(m['start_lng']),
      endLat: _d(m['end_lat']),
      endLng: _d(m['end_lng']),
      startCity: (m['start_city'])?.toString(),
      endCity: (m['end_city'])?.toString(),
      departureTime: dt,
      seatsTotal: _i(m['seats_total']),
      seatsLeft: _i(m['seats_left'] ?? m['available_seats'] ?? m['seats_total']),
      pricePerSeat: _d(m['price_per_seat']),
      notes: (m['notes'])?.toString(),
    );
  }
}

class DriverProfile {
  final int customerId;
  final String? licenseNo;
  final String? city;
  final bool isVerified;

  DriverProfile({
    required this.customerId,
    this.licenseNo,
    this.city,
    required this.isVerified,
  });

  factory DriverProfile.fromJson(Map<String, dynamic> m) {
    int _i(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      if (v is double) return v.toInt();
      return 0;
    }

    bool _b(dynamic v) {
      if (v is bool) return v;
      if (v is num) return v != 0;
      if (v is String) return v == '1' || v.toLowerCase() == 'true';
      return false;
    }

    return DriverProfile(
      customerId: _i(m['customer_id']),
      licenseNo: (m['license_no'] as String?)?.trim(),
      city: (m['city'] as String?)?.trim(),
      isVerified: _b(m['is_verified']),
    );
  }
}

/// Unified shape for the dashboard decision.
class DriverDashboardState {
  final bool isRegistered;
  final bool isVerified;
  final bool isOnline;

  const DriverDashboardState({
    required this.isRegistered,
    required this.isVerified,
    required this.isOnline,
  });

  DriverDashboardState copyWith({
    bool? isRegistered,
    bool? isVerified,
    bool? isOnline,
  }) =>
      DriverDashboardState(
        isRegistered: isRegistered ?? this.isRegistered,
        isVerified: isVerified ?? this.isVerified,
        isOnline: isOnline ?? this.isOnline,
      );
}


/// ------------ DRIVER PRESENCE ------------
/// GET /driver/presence/me
Future<PresenceMe?> driverPresenceMe() async {
  final resp = await makeAuthenticatedRequest('driver/presence/me');
  final json = await handleResponse(resp);
  if (json == null) return null;
  return PresenceMe.fromJson(json);
}

/// PATCH /driver/presence  body: { is_online: 1|0, lat?, lng? }
Future<void> driverPresenceSet(bool online, {double? lat, double? lng}) async {
  final resp = await makeAuthenticatedRequest(
    'driver/presence',
    method: HttpMethodType.POST,
    request: {
      'is_online': online ? 1 : 0,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
    },
  );
  await handleResponse(resp);
}

/// ------------ NEARBY RIDE REQUESTS (for drivers) ------------
/// GET /ride/requests/nearby?lat=..&lng=..&radius_km=..
Future<List<Map<String, dynamic>>> rideRequestsNearby({
  required double lat,
  required double lng,
  double radiusKm = 4,
}) async {
  final resp = await makeAuthenticatedRequest(
    'ride/requests/nearby?lat=$lat&lng=$lng&radius_km=$radiusKm',
  );
  final json = await handleResponse(resp);

  if (json is List) return json.cast<Map<String, dynamic>>();
  if (json is Map && json['data'] is List) {
    return (json['data'] as List).cast<Map<String, dynamic>>();
  }
  return <Map<String, dynamic>>[];
}

/// ------------ RIDE FLOW (driver) ------------
/// POST /rides/{requestId}/accept
Future<RideUI> acceptRideRequest(int requestId) async {
  final resp = await makeAuthenticatedRequest(
    'rides/$requestId/accept',
    method: HttpMethodType.POST,
  );
  final json = await handleResponse(resp);
  final map = (json is Map) ? json : (json['data'] as Map);
  return RideUI.fromMap(map.cast<String, dynamic>());
}

/// GET /rides/me?role=driver&active=1
Future<RideUI?> myActiveRideAsDriver() async {
  final resp = await makeAuthenticatedRequest('rides/me?role=driver&active=1');
  final json = await handleResponse(resp);
  if (json == null) return null;
  if (json is Map && json.isEmpty) return null;
  final map = (json is Map) ? json : (json['data'] as Map?);
  if (map == null || map.isEmpty) return null;
  return RideUI.fromMap(map.cast<String, dynamic>());
}

/// PATCH /rides/{id}/status  body: { status: ... }
Future<RideUI> updateRideStatus(int rideId, String status) async {
  final resp = await makeAuthenticatedRequest(
    'rides/$rideId/status',
    method: HttpMethodType.POST,
    request: {'status': status},
  );
  final json = await handleResponse(resp);
  final map = (json is Map) ? json : (json['data'] as Map);
  return RideUI.fromMap(map.cast<String, dynamic>());
}

/// ------------ LIFT (inter-city) OFFER (driver creates) ------------
/// POST /lift/offers
Future<void> liftCreateOffer({
  required double startLat,
  required double startLng,
  String? startCity,
  required double endLat,
  required double endLng,
  String? endCity,
  required String departureTimeIso, // ISO-8601
  required int seatsTotal,
  required double pricePerSeat,
  String? notes,
  int? vehicleId,
}) async {
  final resp = await makeAuthenticatedRequest(
    'lift/offers',
    method: HttpMethodType.POST,
    request: {
      'start_lat': startLat,
      'start_lng': startLng,
      if (startCity != null) 'start_city': startCity,
      'end_lat': endLat,
      'end_lng': endLng,
      if (endCity != null) 'end_city': endCity,
      'departure_time': departureTimeIso,
      'seats_total': seatsTotal,
      'price_per_seat': pricePerSeat,
      if (notes != null) 'notes': notes,
      if (vehicleId != null) 'vehicle_id': vehicleId,
    },
  );
  await handleResponse(resp);
}

//// ---- LIFT SEARCH ----

/// GET /lift/offers/search?start_lat=&start_lng=&end_lat=&end_lng=&date=YYYY-MM-DD&seats=&pickup_time=
Future<List<LiftOffer>> liftSearchOffers({
  required double startLat,
  required double startLng,
  required double endLat,
  required double endLng,
  String? dateIso, // optional YYYY-MM-DD
  int seats = 1,
  String? pickupTime, // NEW
}) async {
  final qp = <String, String>{
    'start_lat': '$startLat',
    'start_lng': '$startLng',
    'end_lat': '$endLat',
    'end_lng': '$endLng',
    'seats': '$seats',
    if (dateIso != null && dateIso.isNotEmpty) 'date': dateIso,
    if (pickupTime != null) 'pickup_time': pickupTime,
  };

  final query = qp.entries.map((e) => '${e.key}=${Uri.encodeQueryComponent(e.value)}').join('&');

  final resp = await makeAuthenticatedRequest('lift/offers/search?$query');
  final json = await handleResponse(resp);

  List list;
  if (json is List) {
    list = json;
  } else if (json is Map && json['data'] is List) {
    list = json['data'];
  } else {
    list = const [];
  }

  return list
      .whereType<Map>()
      .map((m) => LiftOffer.fromMap(m.cast<String, dynamic>()))
      .toList();
}

//// ---- DRIVER REGISTRATION ----

/// GET /driver/registration/me
/// returns null if not registered (404/empty)
Future<DriverProfile?> driverRegistrationMe() async {
  try {
    final res = await makeAuthenticatedRequest('driver/registration/me');
    final body = await handleResponse(res);

    // No body at all
    if (body == null) return null;

    if (body is! Map) return null;

    final mapBody = Map<String, dynamic>.from(body as Map);

    // API style 1 (current):
    // { "driver_profile": null, "active_vehicle": null }
    final rawProfile = mapBody['driver_profile'];

    // 🔴 Explicitly treat null / missing as "not registered"
    if (rawProfile == null) {
      return null;
    }

    // When driver_profile is a nested object
    if (rawProfile is Map) {
      final profileMap = Map<String, dynamic>.from(rawProfile as Map);
      return DriverProfile.fromJson(profileMap);
    }

    // Fallback: if backend ever returns the profile directly at root
    // e.g. { "id": 1, "name": ... }
    if (!mapBody.containsKey('driver_profile')) {
      return DriverProfile.fromJson(mapBody);
    }

    // Any other weird shape -> treat as not registered
    return null;
  } catch (e) {
    // 404 or any error => no driver profile
    return null;
  }
}


/// ------------ DASHBOARD: unified registration + presence ------------
/// Back-compatible combiner that works with current APIs.
/// - If presence payload already includes is_registered/is_verified, uses those.
/// - Otherwise, it calls driverRegistrationMe() and merges the result.
Future<DriverDashboardState> driverDashboardState() async {
  PresenceMe? presence;
  DriverProfile? profile;

  await Future.wait([
        () async {
      try {
        presence = await driverPresenceMe();
      } catch (_) {
        presence = null;
      }
    }(),
        () async {
      try {
        profile = await driverRegistrationMe();
      } catch (_) {
        profile = null;
      }
    }(),
  ]);

  final bool isOnline = presence?.isOnline ?? false;

  // 🔑 Core rule: you are "registered" only if profile exists
  final bool isRegistered = profile != null;
  final bool isVerified  = profile?.isVerified ?? false;

  return DriverDashboardState(
    isRegistered: isRegistered,
    isVerified: isVerified,
    isOnline: isOnline,
  );
}

// ================= DRIVER + VEHICLE INFO (for Ride Mode) =================



// ================= DRIVER + VEHICLE INFO (for Ride Mode) =================

class DriverVehicleApiInfo {
  final String driverName;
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

  DriverVehicleApiInfo({
    required this.driverName,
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
  });
}

Future<DriverVehicleApiInfo?> fetchDriverVehicleInfo() async {
  try {
    // GET https://propertyvlx.in/public/api/driver/registration/me
    final res = await makeAuthenticatedRequest('driver/registration/me');
    final body = await handleResponse(res);

    if (body == null || body is! Map) return null;

    final map = Map<String, dynamic>.from(body as Map);
    final driver = map['driver_profile'];
    final vehicle = map['active_vehicle'];

    // when no profile or no vehicle -> treat as "no vehicle registered"
    if (driver == null || vehicle == null) {
      return null;
    }

    final d = Map<String, dynamic>.from(driver as Map);
    final v = Map<String, dynamic>.from(vehicle as Map);

    String driverName =
    (d['name'] ?? d['full_name'] ?? d['driver_name'] ?? 'Driver').toString();

    int _toInt(dynamic v) {
      if (v is int) return v;
      if (v is String) return int.tryParse(v) ?? 0;
      if (v is double) return v.toInt();
      return 0;
    }

    final vehicleId = _toInt(v['id']);
    final vehicleTypeId = _toInt(v['vehicle_type']);
    final capacity = _toInt(v['capacity']);

    final make = (v['make'] ?? '').toString();
    final model = (v['model'] ?? '').toString();
    final vehicleName = (v['vehicle_name'] ?? '').toString();
    final company = (v['company'] ?? '').toString();
    final color = (v['color'] ?? '').toString();
    final plateNo = (v['plate_no'] ?? '').toString();
    final isActive = v['is_active'] == true || v['is_active'] == 1 || v['is_active'] == '1';

    return DriverVehicleApiInfo(
      driverName: driverName,
      vehicleId: vehicleId,
      vehicleTypeId: vehicleTypeId,
      make: make,
      model: model,
      vehicleName: vehicleName,
      company: company,
      color: color,
      plateNo: plateNo,
      capacity: capacity,
      isActive: isActive,
    );
  } catch (_) {
    // 404 / error -> no vehicle info
    return null;
  }
}




