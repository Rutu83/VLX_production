// file: lib/model/buyer_match_listing.dart
import 'package:vlx_property/model/list_property.dart';

class BuyerMatchListing {
  final int? buyerRequestId; // <-- must be selected by backend as requests.id AS buyer_request_id
  final Listing listing;

  BuyerMatchListing({
    required this.buyerRequestId,
    required this.listing,
  });

  factory BuyerMatchListing.fromJson(Map<String, dynamic> json) {
    return BuyerMatchListing(
      buyerRequestId: json['buyer_request_id'] == null
          ? null
          : int.tryParse(json['buyer_request_id'].toString()),
      // Reuse your existing Listing.fromJson
      listing: Listing.fromJson(json),
    );
  }
}
