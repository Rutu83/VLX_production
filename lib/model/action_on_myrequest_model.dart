// Model for the "Approved by Others" and "Rejected" tabs response
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';

class ActionedOnMyRequest {
  final int id;
  // Make the nested objects nullable
  final Listing? listing;
  final BuyerRequest? buyerRequest;
  final String? status;
  final int? sellerId;
  final int? buyerId;

  ActionedOnMyRequest({
    required this.id,
    this.listing, // <-- Allow null
    this.buyerRequest, // <-- Allow null
    this.status,
    this.sellerId,
    this.buyerId,
  });

  factory ActionedOnMyRequest.fromJson(Map<String, dynamic> json) {
    return ActionedOnMyRequest(
      id: json['id'],
      status: json['status'],
      sellerId: json['seller_id'],
      buyerId: json['buyer_id'],

      // --- THE UNIVERSAL FIX ---
      // Check if the nested JSON is null before trying to parse it.
      // If it's null, assign null to the property. Otherwise, parse it.
      listing:
          json['listing'] != null ? Listing.fromJson(json['listing']) : null,

      buyerRequest: json['buyer_request'] != null
          ? BuyerRequest.fromJson(json['buyer_request'])
          : null,
    );
  }
}
