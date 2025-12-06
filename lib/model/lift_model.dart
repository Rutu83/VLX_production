class Lift {
  final String id;
  final String driverName;
  final String vehicleDetails; // e.g., "Maruti Swift Dzire - MH 12 AB 1234"
  final String startCity;
  final String endCity;
  final DateTime dateTime;
  final List<String> stops;
  final int availableSeats;
  final double pricePerSeat;
  final double driverRating;

  Lift({
    required this.id,
    required this.driverName,
    required this.vehicleDetails,
    required this.startCity,
    required this.endCity,
    required this.dateTime,
    required this.stops,
    required this.availableSeats,
    required this.pricePerSeat,
    required this.driverRating,
  });
}