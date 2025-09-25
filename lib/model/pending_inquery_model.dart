import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';

class PendingInquiry {
  final Listing property;
  final List<BuyerRequest> inquiries;
  final String flow;

  PendingInquiry({
    required this.property,
    required this.inquiries,
    required this.flow,
  });

  factory PendingInquiry.fromJson(Map<String, dynamic> json) {
    try {
      List<BuyerRequest> parsedInquiries = [];
      final dynamic inquiriesData = json['inquiries'];

      if (inquiriesData is List) {
        parsedInquiries = inquiriesData
            .map((i) => BuyerRequest.fromJson(i as Map<String, dynamic>))
            .where((request) => request != null)
            .toList();
      } else if (inquiriesData is Map) {
        parsedInquiries = inquiriesData.values
            .map((i) => BuyerRequest.fromJson(i as Map<String, dynamic>))
            .where((request) => request != null)
            .toList();
      } else {
        print('Invalid inquiries data format: $inquiriesData');
      }

      return PendingInquiry(
        property: Listing.fromJson(json['property']),
        inquiries: parsedInquiries,
        flow: json['flow'] as String? ?? 'unknown',
      );
    } catch (e) {
      print('Error parsing PendingInquiry: $e, JSON: $json');
      rethrow; // Let the caller handle the error
    }
  }
}
