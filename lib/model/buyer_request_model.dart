import 'package:vlx_property/model/models.dart';

double? _tryParseDouble(dynamic value) {
  if (value == null) return null;
  return double.tryParse(value.toString());
}

class BuyerRequest {
  final int id;
  final int customerId; // <-- ADD THIS
  final String requestType;
  final String subType;
  final String? details;
  final String status;
  final int matchesCount;
  final String createdAt;
  final String? address; // This is the desired LOCATION for the request

  // --- REQUESTER'S DETAILS (Submitted with the request) ---
  final String requesterName;
  final String? requesterMobile;
  final String?
      requesterAddress; // The requester's own address at time of request
  final String? requesterCaste;
  final String? requesterReligion;
  final String? requesterNationality;
  final int? numberOfPersons; // MODIFICATION: Make nullable
  final double? feesPaid; // MODIFICATION: Make nullable

  // --- LOCATION FIELDS ---
  final double? latitude; // <-- ADD THIS
  final double? longitude; // <-- ADD THIS

  // --- NESTED USER PROFILE ---
  // The full, current profile of the customer who made the request.
  final UserData? customer;
  final String? commercialSubtype;

  BuyerRequest({
    required this.id,
    required this.customerId, // <-- ADD THIS
    required this.requestType,
    required this.subType,
    required this.status,
    required this.matchesCount,
    required this.createdAt,
    this.details,
    this.address,
    this.latitude, // <-- ADD THIS
    this.longitude, // <-- ADD THIS
    // Requester's historical data
    required this.requesterName,
    this.requesterMobile,
    this.requesterAddress,
    this.requesterCaste,
    this.requesterReligion,
    this.requesterNationality,
    this.numberOfPersons,
    this.feesPaid,
    this.commercialSubtype,

    // Link to the current user profile
    this.customer,
  });

  factory BuyerRequest.fromJson(Map<String, dynamic> json) {
    return BuyerRequest(
      id: json['id'],
      customerId: json['customer_id'], // <-- ADD THIS
      requestType: json['request_type'] ?? '',
      subType: json['sub_type'] ?? '',
      details: json['details'],
      status: json['status'] ?? 'unknown',
      matchesCount: json['matches_count'] ?? 0,
      createdAt: json['created_at'] ?? '',
      address: json['address'], // The desired location for the request
      latitude: _tryParseDouble(json['latitude']), // <-- ADD THIS
      longitude: _tryParseDouble(json['longitude']), // <-- ADD THIS

      // --- Parsing for all requester fields ---
      requesterName: json['requester_name'] ?? 'N/A',
      requesterMobile: json['requester_mobile'],
      requesterAddress: json['requester_address'],
      requesterCaste: json['requester_caste'],
      requesterReligion: json['requester_religion'],
      requesterNationality: json['requester_nationality'],
      numberOfPersons: json['number_of_persons'], // Can be null
      feesPaid: (json['fees_paid'] as num?)?.toDouble(), // Safely parse
      commercialSubtype: json['commercial_subtype'],

      // --- Parsing for the nested customer object ---
      customer:
          json['customer'] != null ? UserData.fromJson(json['customer']) : null,
    );
  }

  BuyerRequest.minimal({
    required int id,
    required int customerId,
    String requestType = 'property',
    String subType = '',
    String status = 'pending',
    int matchesCount = 0,
    String? address,
    double? latitude,
    double? longitude,
    String requesterName = 'Unknown',
    String? requesterMobile,
    String? requesterAddress,
    String? requesterCaste,
    String? requesterReligion,
    String? requesterNationality,
    int? numberOfPersons,
    double? feesPaid,
    String? commercialSubtype,
    UserData? customer,
    String? createdAt,
    String? details,
  }) : this(
    id: id,
    customerId: customerId,
    requestType: requestType,
    subType: subType,
    status: status,
    matchesCount: matchesCount,
    createdAt: createdAt ?? DateTime.now().toIso8601String(),
    details: details,
    address: address,
    latitude: latitude,
    longitude: longitude,
    requesterName: requesterName,
    requesterMobile: requesterMobile,
    requesterAddress: requesterAddress,
    requesterCaste: requesterCaste,
    requesterReligion: requesterReligion,
    requesterNationality: requesterNationality,
    numberOfPersons: numberOfPersons,
    feesPaid: feesPaid,
    commercialSubtype: commercialSubtype,
    customer: customer,
  );
}
