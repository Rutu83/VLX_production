// lib/utils/enums.dart

// For the Residential vs. Commercial property choice.
enum PropertyType { residential, commercial }

// For the 'New' vs 'Resell' property condition.
enum PropertyCondition { isNew, isResell, new_property, resale }

// For the Commercial property sub-types.
enum CommercialSubType { plot, land, commercial_house }

// For the main home screen categories.
enum CategoryType { realEstate, vehicle, rent, pgHostel }

// For the status of a user's outgoing request.
enum RequestStatus { pending, approved, rejected }

// For the status of an owner's property listing.
// Renamed from the conflicting 'PropertyStatus' to avoid errors.
enum ListingStatus { active, rented, sold, closed }

enum VehicleType {
  twoAndThreeWheeler,
  fourWheeler,
  other,
}

enum AnimalType {
  cow,
  buffalo,
  otherAnimal, // Use a name that directly translates to the API string
}

// NEW: For the fuel type selection in the four-wheeler form.
enum FuelType { petrol, diesel, cng, electric, hybrid }

// NEW: For the owner number selection in the four-wheeler form.
enum OwnerNumber { first, second, third, fourthOrMore }
// lib/utils/enums.dart

// NEW: For the Customer vs. Owner role selection
enum UserRole { customer, owner }

// For the PG vs. Hostel choice.
enum AccommodationType { pg, hostel }
