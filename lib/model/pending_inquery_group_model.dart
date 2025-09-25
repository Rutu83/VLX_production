// Note: This file was originally 'pending_inquery_model.dart'.
// It's been corrected but is no longer used for the 'Pending' tab in RequestsScreen.
// Its purpose is to show a seller's perspective.
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';

class PropertyInquiryGroup {
  // Renamed from PendingInquiry
  final Listing property;
  final List<BuyerRequest> inquiries;
  final String flow;

  PropertyInquiryGroup({
    required this.property,
    required this.inquiries,
    required this.flow,
  });

  factory PropertyInquiryGroup.fromJson(Map<String, dynamic> json) {
    try {
      // This check prevents the original error if this model is used with wrong data.
      if (json['property'] == null) {
        throw FormatException(
            'The "property" key is missing in JSON for PropertyInquiryGroup.');
      }

      List<BuyerRequest> parsedInquiries = [];
      final dynamic inquiriesData = json['inquiries'];

      if (inquiriesData is List) {
        parsedInquiries = inquiriesData
            .map((i) => BuyerRequest.fromJson(i as Map<String, dynamic>))
            .toList();
      } else if (inquiriesData is Map) {
        parsedInquiries = inquiriesData.values
            .map((i) => BuyerRequest.fromJson(i as Map<String, dynamic>))
            .toList();
      }

      return PropertyInquiryGroup(
        property: Listing.fromJson(json['property']),
        inquiries: parsedInquiries,
        flow: json['flow'] as String? ?? 'unknown',
      );
    } catch (e) {
      print('Error parsing PropertyInquiryGroup: $e, JSON: $json');
      rethrow;
    }
  }
}
