// Helper functions (keep these at the top of your file)
double? _tryParseDouble(dynamic value) {
  if (value == null) return null;
  if (value is double) return value;
  if (value is int) return value.toDouble();
  return double.tryParse(value.toString());
}

int? _tryParseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  return null;
}

class Listing {
  final int id;
  final int sellerId;
  final String listingType;
  final String propertyType;
  final String address;
  final String status;
  final String? description;
  final double? price;
  final int? modelYear;
  final int? kmsDriven;
  final int? animalAge;
  final String? vehicleBrand;
  final String? vehicleCompany;
  final String? vehicleNumber;
  final String? fuelType;
  final String? ownerNumber;
  final int matchesCount;
  final List<String>? images;
  final String sellerName;
  final String? sellerAddress;
  final String? sellerCaste;
  final String? sellerReligion;
  final String? sellerNationality;
  final String sellerMobile;
  final double? latitude;
  final double? longitude;
  final String? condition;
  final String? commercialSubtype;
  final double? feesPaid;
  final double? areaSqft;
  final double? areaAcre;
  final String? propertySubType;
  final String? age;
  final String? color;

  Listing({
    required this.id,
    required this.sellerId,
    required this.listingType,
    required this.propertyType,
    required this.address,
    required this.status,
    required this.matchesCount,
    required this.sellerName,
    required this.sellerMobile,
    this.sellerAddress,
    this.sellerCaste,
    this.sellerReligion,
    this.sellerNationality,
    this.description,
    this.price,
    this.vehicleBrand,
    this.modelYear,
    this.kmsDriven,
    this.images,
    this.vehicleCompany,
    this.vehicleNumber,
    this.fuelType,
    this.ownerNumber,
    this.latitude,
    this.longitude,
    this.condition,
    this.commercialSubtype,
    this.areaSqft,
    this.areaAcre,
    this.propertySubType,
    this.age,
    this.color,
    this.feesPaid,
    this.animalAge,
  });

  // --- THIS IS THE FULLY CORRECTED AND SAFE FACTORY CONSTRUCTOR ---
  factory Listing.fromJson(Map<String, dynamic> json) {
    return Listing(
      // --- Required integer fields with fallback ---
      id: _tryParseInt(json['id']) ?? 0,
      sellerId:
          _tryParseInt(json['customer_id']) ?? 0, // Mapped from customer_id
      matchesCount: _tryParseInt(json['matches_count']) ?? 0,

      // --- Nullable integer fields ---
      modelYear: _tryParseInt(json['model_year']),
      kmsDriven: _tryParseInt(json['kms_driven']),
      animalAge: _tryParseInt(json['animal_age']),

      // --- Nullable double fields ---
      price: _tryParseDouble(json['price']),
      feesPaid: _tryParseDouble(json['fees_paid']),
      areaSqft: _tryParseDouble(json['area_sqft']),
      areaAcre: _tryParseDouble(json['area_acre']),
      latitude: _tryParseDouble(json['latitude']),
      longitude: _tryParseDouble(json['longitude']),

      // --- Required string fields with fallback ---
      listingType: json['listing_type'] ?? '',
      propertyType: json['property_type'] ?? '',
      address: json['address'] ?? 'No address provided',
      status: json['status'] ?? 'unknown',
      sellerName: json['seller_name'] ?? 'N/A',
      sellerMobile: json['seller_mobile'] ?? 'N/A',

      // --- Nullable string fields ---
      description: json['description'],
      sellerAddress: json['seller_address'],
      sellerCaste: json['seller_caste'],
      sellerReligion: json['seller_religion'],
      sellerNationality: json['seller_nationality'],
      condition: json['condition'],
      commercialSubtype: json['commercial_subtype'],
      propertySubType: json['property_subtype'],
      age: json['animal_age']
          ?.toString(), // Use animal_age for the 'age' string field
      color: json['color'],
      vehicleBrand: json['vehicle_brand'],
      vehicleCompany: json['vehicle_company'],
      vehicleNumber: json['vehicle_number'],
      fuelType: json['fuel_type'],
      ownerNumber: json['owner_number'],

      // --- List field ---
      images: json['images'] != null && json['images'] is List
          ? List<String>.from(json['images'])
          : null,
    );
  }
}
