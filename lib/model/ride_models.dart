// lib/models/ride_models.dart

// A simple model for the summary card on the dashboard.
class RideHistorySummary {
  final int offeredRides;
  final int requestedTrips;
  final int pendingRequests;

  RideHistorySummary({
    required this.offeredRides,
    required this.requestedTrips,
    required this.pendingRequests,
  });
}