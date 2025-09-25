// lib/model/inquiry_item_model.dart

import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/model/pending_inquiry_item_model.dart';

// This is a safe parsing helper function. It's good practice to keep it.
int? _tryParseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is String) return int.tryParse(value);
  return null;
}

// This is our new "Actioned" model structure.
class ActionedInquiry {
  final int id;
  final Listing? listing;
  final BuyerRequest? buyerRequest;
  final String status;
  // --- MODIFICATION: Added missing fields from your JSON ---
  final int sellerId;
  final int buyerId;
  final int listingId;
  final int buyerRequestId;

  ActionedInquiry({
    required this.id,
    required this.listing,
    required this.buyerRequest,
    required this.status,
    // --- MODIFICATION: Added to constructor ---
    required this.sellerId,
    required this.buyerId,
    required this.listingId,
    required this.buyerRequestId,
  });

  // --- THIS IS THE CORRECTED fromJson FACTORY ---
  factory ActionedInquiry.fromJson(Map<String, dynamic> json) {
    return ActionedInquiry(
      // --- MODIFICATION: Safely parse all integer IDs from the top level ---
      id: _tryParseInt(json['id']) ?? 0,
      listingId: _tryParseInt(json['listing_id']) ?? 0,
      buyerRequestId: _tryParseInt(json['buyer_request_id']) ?? 0,
      sellerId: _tryParseInt(json['seller_id']) ?? 0,
      buyerId: _tryParseInt(json['buyer_id']) ?? 0,

      // --- Existing fields ---
      status: json['status'] ?? 'unknown',
      listing:
          json['listing'] != null ? Listing.fromJson(json['listing']) : null,
      buyerRequest: json['buyer_request'] != null
          ? BuyerRequest.fromJson(json['buyer_request'])
          : null,
    );
  }
}

// This is the UNIVERSAL WRAPPER model.
// No changes are needed here.
class InquiryItem {
  final PendingInquiryItem? pendingItem;
  final ActionedInquiry? actionedItem;

  InquiryItem({this.pendingItem, this.actionedItem});

  // This is the SMART PARSER.
  // No changes are needed here.
  factory InquiryItem.fromJson(Map<String, dynamic> json) {
    // If the JSON contains an "actionedItem" key, it's from our new unified API
    if (json.containsKey('actionedItem') && json['actionedItem'] != null) {
      return InquiryItem(
          actionedItem: ActionedInquiry.fromJson(json['actionedItem']));
    }
    // If the JSON has a "flow" key, we know it's a PENDING item.
    else if (json.containsKey('flow')) {
      return InquiryItem(pendingItem: PendingInquiryItem.fromJson(json));
    }
    // Fallback: If it's neither, it might be an older format of an actioned item.
    // This makes the parser backward-compatible.
    else {
      return InquiryItem(actionedItem: ActionedInquiry.fromJson(json));
    }
  }
}
