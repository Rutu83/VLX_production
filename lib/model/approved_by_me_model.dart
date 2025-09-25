import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/model/models.dart';

class ApprovedByMeInquiry {
  final int id;
  final Listing listing;
  final UserData buyer;

  ApprovedByMeInquiry(
      {required this.id, required this.listing, required this.buyer});

  factory ApprovedByMeInquiry.fromJson(Map<String, dynamic> json) {
    return ApprovedByMeInquiry(
      id: json['id'],
      listing: Listing.fromJson(json['listing']),
      buyer: UserData.fromJson(json['buyer']),
    );
  }
}
