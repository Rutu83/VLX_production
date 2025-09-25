import 'package:vlx_property/model/pending_inquery_group_model.dart';
import 'package:vlx_property/model/pending_request_match_model.dart';

class PendingInquiryItem {
  final String flow;
  final PendingRequestMatch? buyerFlowData;
  final PropertyInquiryGroup? sellerFlowData;

  PendingInquiryItem({
    required this.flow,
    this.buyerFlowData,
    this.sellerFlowData,
  });

  factory PendingInquiryItem.fromJson(Map<String, dynamic> json) {
    // The 'flow' key from the API determines which model to use for parsing.
    final String flow = json['flow'] as String? ?? 'buyer_initiated';

    if (flow == 'seller_initiated') {
      // This JSON is for a seller: it contains one 'property' and many 'inquiries'.
      return PendingInquiryItem(
        flow: flow,
        sellerFlowData: PropertyInquiryGroup.fromJson(json),
        buyerFlowData: null,
      );
    } else {
      // This JSON is for a buyer: it contains one 'request' and many 'matched_listings'.
      return PendingInquiryItem(
        flow: flow,
        buyerFlowData: PendingRequestMatch.fromJson(json),
        sellerFlowData: null,
      );
    }
  }
}
