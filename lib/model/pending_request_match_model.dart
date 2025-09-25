import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';

class PendingRequestMatch {
  final BuyerRequest request;
  final List<Listing> matchedListings;

  PendingRequestMatch({
    required this.request,
    required this.matchedListings,
  });

  factory PendingRequestMatch.fromJson(Map<String, dynamic> json) {
    try {
      // Ensure the required keys exist before parsing
      if (json['request'] == null || json['matched_listings'] == null) {
        throw FormatException(
            'Invalid JSON for PendingRequestMatch: Missing keys');
      }

      // Parse the list of matched listings
      final listingsData = json['matched_listings'] as List;
      final List<Listing> parsedListings = listingsData
          .map((i) => Listing.fromJson(i as Map<String, dynamic>))
          .toList();

      return PendingRequestMatch(
        request: BuyerRequest.fromJson(json['request'] as Map<String, dynamic>),
        matchedListings: parsedListings,
      );
    } catch (e) {
      print('Error parsing PendingRequestMatch: $e, JSON: $json');
      rethrow;
    }
  }
}
