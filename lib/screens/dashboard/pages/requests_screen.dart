import 'dart:math'; // Added for distance calculation

import 'package:cached_network_image/cached_network_image.dart';
import 'package:collection/collection.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:shimmer/shimmer.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/inquiry_item_model.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/model/pending_inquery_group_model.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/utils/colors.dart';
import 'package:vlx_property/utils/widgets/full_screen_image_viewer.dart';
import '../../property/buyer_seller_selection_screen.dart';

const String BASE_IMAGE_URL = 'https://propertyvlx.in/storage/app/public/';

class RequestsScreen extends StatefulWidget {
  // 🔹 Buyer request location (for distance in “For Buyer” tab)
  final double? buyerLat;
  final double? buyerLng;
  final String? buyerAddress;

  const RequestsScreen({
    super.key,
    this.buyerLat,
    this.buyerLng,
    this.buyerAddress,
  });

  @override
  State<RequestsScreen> createState() => _RequestsScreenState();
}

class _RequestsScreenState extends State<RequestsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;

  // --- State variable for the buyer tab is now a simple List<Listing> ---
  List<Listing> _forBuyerMatches = [];
  List<InquiryItem> _pendingItems = [];
  List<InquiryItem> _allApprovedItems = [];
  List<InquiryItem> _rejected = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    if (mounted) setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        getPendingMatchesForBuyer(), // For Buyer - Returns List<Listing>
        getPendingInquiries(), // For Seller
        getApprovedRequests(),
        getRejectedRequests(),
      ]);
      if (!mounted) return;
      setState(() {
        print('print ------ ${results[0]}');
        _forBuyerMatches = results[0] as List<Listing>;
        _pendingItems = results[1] as List<InquiryItem>;
        _allApprovedItems = results[2] as List<InquiryItem>;
        _rejected = results[3] as List<InquiryItem>;
      });
    } catch (e) {
      if (mounted) {
        toast('Failed to load data: ${e.toString()}', bgColor: Colors.red);
        print('Error in _fetchAllData: $e');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _handleAction(int listingId, int buyerRequestId, String status) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );
    try {
      await actionInquiry(listingId, buyerRequestId, status);
      toast("Action successful!",
          bgColor: status == 'approved' ? primaryColor : Colors.orange);
      await _fetchAllData();
    } catch (e) {
      toast("Action failed: ${e.toString()}", bgColor: Colors.red);
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _launchMaps(double? lat, double? lng) async {
    if (lat == null || lng == null) {
      toast('Location data is not available.');
      return;
    }
    final uri =
    Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        toast('Could not open maps.');
      }
    } catch (e) {
      toast('Error launching maps: ${e.toString()}', bgColor: Colors.red);
    }
  }

  // --- Helper to dial a phone number ---
  Future<void> _dialNumber(String? phoneNumber) async {
    if (phoneNumber.isEmptyOrNull) {
      toast('Contact number is not available.');
      return;
    }
    final Uri dialUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      if (await canLaunchUrl(dialUri)) {
        await launchUrl(dialUri);
      } else {
        toast('Could not open the dialer.');
      }
    } catch (e) {
      toast('An error occurred: ${e.toString()}', bgColor: Colors.red);
    }
  }

  // --- Helper to calculate distance between two coordinates ---
  double _calculateDistance(
      double? lat1, double? lon1, double? lat2, double? lon2) {
    if (lat1 == null || lon1 == null || lat2 == null || lon2 == null) {
      return -1;
    }
    var p = 0.017453292519943295; // Math.PI / 180
    var c = cos;
    var a = 0.5 -
        c((lat2 - lat1) * p) / 2 +
        c(lat1 * p) * c(lat2 * p) * (1 - c((lon2 - lon1) * p)) / 2;
    double distanceInKm = 12742 * asin(sqrt(a)); // 2 * R; R = 6371 km
    return distanceInKm;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text('Inquiries',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: colorScheme.onSurface)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.grey.shade200,
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: false,
          indicatorColor: primaryColor,
          labelColor: primaryColor,
          unselectedLabelColor: colorScheme.onSurfaceVariant,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.poppins(),
          tabs: const [
            Tab(text: 'For Buyer'),
            Tab(text: 'For Seller'),
            Tab(text: 'Approved'),
            Tab(text: 'Rejected'),
          ],
        ),
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
          controller: _tabController,
          children: [
            _buildForBuyerTab(_forBuyerMatches),
            _buildPendingInquiriesTab(_pendingItems),
            _buildActionedTab(_allApprovedItems, 'approved'),
            _buildActionedTab(_rejected, 'rejected'),
          ],
        ),
      ),
    );
  }

  // --- UPDATED “FOR BUYER” TAB: shows distance using buyerLat/buyerLng ---
  Widget _buildForBuyerTab(List<Listing> data) {
    final filtered = data.where((l) {
      final t = l.listingType.toLowerCase();
      return t == 'property' ||
          t == 'rent' ||
          t == 'pg_hostel' ||
          t == 'vehicle' ||
          t == 'animal';
    }).toList();

    return _buildTabContent(
      data: filtered,
      emptyIcon: Icons.search_off_rounded,
      emptyTitle: "No Property Matches",
      emptyMessage: "We couldn't find any properties matching your requests.",
      itemBuilder: (context, index) {
        final listing = filtered[index];

        // buyer request ↔ property distance
        String? distanceText;
        if (widget.buyerLat != null &&
            widget.buyerLng != null &&
            listing.latitude != null &&
            listing.longitude != null) {
          final d = _calculateDistance(
            widget.buyerLat,
            widget.buyerLng,
            listing.latitude,
            listing.longitude,
          );
          if (d >= 0) {
            distanceText =
            d < 1 ? '${(d * 1000).toStringAsFixed(0)} m away' : '${d.toStringAsFixed(1)} km away';
          }
        }
        return _BuyerMatchCard(
          listing: listing,
          onSendInquiry: () => _handleAction(listing.id, 0, 'approved'),
          distanceText: distanceText,
          buyerAddress: widget.buyerAddress,
        );
      },
    );
  }

  // --- ALL ORIGINAL METHODS BELOW ARE RESTORED AND PRESERVED ---

  Widget _buildUniversalInfoCard({
    required Widget header,
    required Listing listing,
    List<Widget>? requesterDetailsContent,
    String? requesterDetailsTitle,
    required Widget actions,
    bool showItemSpecifics = true,
    bool showDescription = true,
    bool showImageGallery = true,
    VoidCallback? onItemSpecificsMapIconTap,
  }) {
    return _buildBaseCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: header,
          ),
          if (showImageGallery) _CardImageGallery(listing: listing),
          if (showItemSpecifics)
            _buildSection(
              title: 'Item Specifics',
              content: _buildItemSpecifics(
                listing,
                onMapIconTap: onItemSpecificsMapIconTap,
              ),
            ),
          if (requesterDetailsContent != null &&
              requesterDetailsContent.isNotEmpty)
            _buildSection(
              title: requesterDetailsTitle ?? "Details",
              content: requesterDetailsContent,
            ),
          if (showDescription &&
              listing.description != null &&
              listing.description!.isNotEmpty)
            _buildSection(
              title: 'Description',
              content: [
                Text(
                  listing.description!,
                  style: GoogleFonts.poppins(
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                )
              ],
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: actions,
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent<T>({
    required List<T> data,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptyMessage,
    required Widget Function(BuildContext, int) itemBuilder,
  }) {
    if (data.isEmpty) {
      return _buildEmptyState(
          icon: emptyIcon, title: emptyTitle, message: emptyMessage);
    }
    return RefreshIndicator(
      onRefresh: _fetchAllData,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
        itemCount: data.length,
        itemBuilder: itemBuilder,
      ),
    );
  }

  Widget _buildPendingInquiriesTab(List<InquiryItem> data) {
    return _buildTabContent(
      data: data,
      emptyIcon: Icons.hourglass_empty_rounded,
      emptyTitle: "No Pending Items",
      emptyMessage: "You have no new customer inquiries for your listings.",
      itemBuilder: (context, index) {
        final pendingItem = data[index].pendingItem;
        if (pendingItem == null) return const SizedBox.shrink();

        final sellerData = pendingItem.sellerFlowData;
        if (pendingItem.flow == 'seller_initiated' && sellerData != null) {
          return _buildSellerViewCardGroup(sellerData);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildActionedTab(List<InquiryItem> data, String type) {
    IconData icon;
    String title, message;
    switch (type) {
      case 'approved':
        icon = Icons.check_circle_outline_rounded;
        title = "No Approved Items";
        message = "You have no approved inquiries or requests from sellers.";
        break;
      case 'rejected':
        icon = Icons.cancel_outlined;
        title = "No Rejected Items";
        message = "You do not have any rejected inquiries or requests.";
        break;
      default:
        icon = Icons.info_outline;
        title = "No Items";
        message = "Nothing to see here.";
        break;
    }

    if (type == 'approved') {
      final allApproved =
      data.map((item) => item.actionedItem).whereNotNull().toList();

      final viewerIsSellerItems = <ActionedInquiry>[];
      final viewerIsBuyerItems = <ActionedInquiry>[];

      for (final item in allApproved) {
        if (item.listing?.sellerId.toString() == appStore.userId.toString()) {
          viewerIsSellerItems.add(item);
        } else {
          viewerIsBuyerItems.add(item);
        }
      }

      final groupedByProperty = groupBy<ActionedInquiry, int>(
        viewerIsSellerItems,
            (item) => item.listing!.id,
      );

      final groupedKeys = groupedByProperty.keys.toList();
      final totalItems = groupedKeys.length + viewerIsBuyerItems.length;

      if (totalItems == 0) {
        return _buildEmptyState(icon: icon, title: title, message: message);
      }

      return RefreshIndicator(
        onRefresh: _fetchAllData,
        child: ListView.builder(
          padding:
          const EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
          itemCount: totalItems,
          itemBuilder: (context, index) {
            if (index < groupedKeys.length) {
              final propertyId = groupedKeys[index];
              final inquiriesForProperty = groupedByProperty[propertyId]!;
              return _buildApprovedSellerGroupCard(inquiriesForProperty);
            } else {
              final buyerItemIndex = index - groupedKeys.length;
              final item = viewerIsBuyerItems[buyerItemIndex];
              return _buildRequestCard(item, 'approved');
            }
          },
        ),
      );
    }

    return _buildTabContent(
      data: data,
      emptyIcon: icon,
      emptyTitle: title,
      emptyMessage: message,
      itemBuilder: (context, index) {
        final actionedItem = data[index].actionedItem;
        if (actionedItem == null) return const SizedBox.shrink();
        return _buildRequestCard(actionedItem, actionedItem.status);
      },
    );
  }

  Widget _buildSellerViewCardGroup(PropertyInquiryGroup item) {
    final property = item.property;
    if (property == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildGroupHeader(
            'Inquiries for: ${property.listingType.capitalizeFirstLetter()} - ${property.propertyType.capitalizeFirstLetter()}'),
        ...item.inquiries
            .map((request) =>
            _buildIndividualPendingInquiryCard(request, property))
            .toList(),
      ],
    );
  }

  Widget _buildIndividualPendingInquiryCard(
      BuyerRequest request, Listing property) {
    String dynamicTitle =
        'Inquiry for: ${property.listingType.capitalizeFirstLetter()} - ${property.propertyType.capitalizeFirstLetter()}';

    return _buildUniversalInfoCard(
      listing: property,
      showItemSpecifics: false,
      showDescription: false,
      showImageGallery: false,
      header: _buildCardHeader(
        icon: Icons.person_search_outlined,
        iconBgColor: primaryColor.withOpacity(0.1),
        iconColor: primaryColor,
        title: dynamicTitle,
        subtitle: 'From ${request.requesterName}',
      ),
      requesterDetailsTitle: "Requester Details",
      requesterDetailsContent: _buildRequesterDetails(request, property),
      actions: _buildCardActions(
        positiveText: 'Approve',
        negativeText: 'Reject',
        positiveColor: primaryColor,
        onPositive: () => _handleAction(property.id, request.id, 'approved'),
        onNegative: () => _handleAction(property.id, request.id, 'rejected'),
      ),
    );
  }

  Widget _buildRequestCard(ActionedInquiry item, String status) {
    final listing = item.listing;
    final buyerRequest = item.buyerRequest;
    if (listing == null || buyerRequest == null) return const SizedBox.shrink();

    final isApproved = status == 'approved';
    final viewerIsSeller =
        listing.sellerId.toString() == appStore.userId.toString();
    final theme = Theme.of(context);

    String title, subtitle;
    bool showItemSpecifics = false;
    bool showDescription = false;
    bool showImageGallery = false;
    String detailsTitle = "";
    List<Widget> contactDetails = [];
    VoidCallback? mapTapHandler;

    if (viewerIsSeller) {
      subtitle = 'Inquiry from ${buyerRequest.requesterName}';
      if (isApproved) {
        String propType = listing.propertyType.capitalizeFirstLetter();
        String propSubType = listing.listingType.capitalizeFirstLetter();
        String condition = listing.condition?.capitalizeFirstLetter() ?? '';

        if (listing.listingType == 'property' &&
            condition.isNotEmpty &&
            (propType == 'Residential' || propType == 'Commercial')) {
          title = 'Approved: $propType - $condition';
        } else {
          title = 'Approved:  $propSubType - $propType';
        }
        showItemSpecifics = true;
        showDescription = false;
        showImageGallery = false;
        detailsTitle = "Buyer's Details";
        contactDetails = _buildBuyerDetailsForSellerView(buyerRequest, listing);
        mapTapHandler = null;
      } else {
        title = 'You Rejected Inquiry';
      }
    } else {
      subtitle = 'From seller ${listing.sellerName}';
      if (isApproved) {
        title = 'Request Approved';
        showItemSpecifics = true;
        showDescription = true;
        showImageGallery = true;
        detailsTitle = "Seller's Details";
        contactDetails = _buildSellerDetailsForBuyerView(listing, buyerRequest);
        mapTapHandler = () => _launchMaps(listing.latitude, listing.longitude);
      } else {
        title = 'Request Rejected';
        showItemSpecifics = true;
        showDescription = true;
        showImageGallery = true;
        mapTapHandler = null;
      }
    }

    return _buildUniversalInfoCard(
      listing: listing,
      showItemSpecifics: showItemSpecifics,
      showDescription: showDescription,
      showImageGallery: showImageGallery,
      onItemSpecificsMapIconTap: mapTapHandler,
      header: _buildCardHeader(
        leadingWidget: isApproved
            ? Container(
          width: 44,
          height: 44,
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: const CircleAvatar(
            radius: 32,
            backgroundColor: Colors.white,
            backgroundImage: AssetImage('assets/logo.jpg'),
          ),
        )
            : null,
        icon: isApproved ? null : Icons.cancel_outlined,
        iconBgColor: theme.colorScheme.error.withOpacity(0.1),
        iconColor: theme.colorScheme.error,
        title: title,
        subtitle: subtitle,
        badge: _buildStatusBadge(isApproved ? 'Approved' : 'Rejected',
            isError: !isApproved),
      ),
      requesterDetailsTitle: detailsTitle,
      requesterDetailsContent: contactDetails,
      actions: !isApproved
          ? Padding(
        padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: primaryColor,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.call_outlined, size: 20),
            label: Text(
              viewerIsSeller ? 'Contact Buyer' : 'Contact Seller',
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
            ),
            onPressed: () async {
              final String? phoneNumber = viewerIsSeller
                  ? buyerRequest.requesterMobile
                  : listing.sellerMobile;
              _dialNumber(phoneNumber);
            },
          ),
        ),
      )
          : Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton.icon(
                icon: const Icon(Icons.delete_forever_outlined, size: 18),
                label: const Text('Dismiss'),
                onPressed: () => toast('Dismissed'),
                style: TextButton.styleFrom(
                    foregroundColor: theme.colorScheme.error))
          ],
        ),
      ),
    );
  }

  Widget _buildApprovedSellerGroupCard(List<ActionedInquiry> inquiries) {
    final listing = inquiries.first.listing;
    if (listing == null) return const SizedBox.shrink();

    final buyerRequests =
    inquiries.map((i) => i.buyerRequest).whereNotNull().toList();
    if (buyerRequests.isEmpty) return const SizedBox.shrink();

    String title =
        'Approved: ${listing.listingType.capitalizeFirstLetter()} - ${listing.propertyType.capitalizeFirstLetter()}';

    return _buildUniversalInfoCard(
      listing: listing,
      showItemSpecifics: true,
      showDescription: true,
      showImageGallery: true,
      onItemSpecificsMapIconTap: () =>
          _launchMaps(listing.latitude, listing.longitude),
      header: _buildCardHeader(
        icon: _getIconForListing(listing),
        iconBgColor: primaryColor.withOpacity(0.1),
        iconColor: primaryColor,
        title: title,
        subtitle: "${buyerRequests.length} approved inquiry(s) for this item.",
      ),
      requesterDetailsTitle: "Approved Buyers",
      requesterDetailsContent: buyerRequests
          .map((buyer) => _buildApprovedBuyerInfo(buyer, listing))
          .toList(),
      actions: const SizedBox.shrink(),
    );
  }

  Widget _buildApprovedBuyerInfo(BuyerRequest buyerRequest, Listing listing) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: Colors.white,
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ..._buildBuyerDetailsForSellerView(buyerRequest, listing),
          const Divider(height: 24),
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                icon: const Icon(Icons.call_outlined, size: 20),
                label: Text(
                  'Contact ${buyerRequest.requesterName.split(' ').first}',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                ),
                onPressed: () => _dialNumber(buyerRequest.requesterMobile),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildBuyerDetailsForSellerView(
      BuyerRequest buyerRequest, Listing listing) {
    final details = <Widget>[];

    // Distance
    final distance = _calculateDistance(buyerRequest.latitude,
        buyerRequest.longitude, listing.latitude, listing.longitude);
    if (distance >= 0) {
      String distanceText = distance < 1
          ? '${(distance * 1000).toStringAsFixed(0)} m'
          : '${distance.toStringAsFixed(1)} km';
      details.add(_buildDetailRow(
          Icons.social_distance_outlined, 'Distance', '$distanceText away'));
    }

    details.add(_buildDetailRow(
        Icons.person_outline, 'Contact Name', buyerRequest.requesterName));

    if (listing.price != null) {
      details.add(_buildDetailRow(Icons.currency_rupee_outlined, 'Bid Price',
          listing.price.toString()));
    }

    details.add(_buildClickablePhoneRow(
        Icons.phone_outlined, 'Mobile', buyerRequest.requesterMobile));

    details.add(_buildDetailRow(Icons.home_outlined, "Buyer's Address",
        buyerRequest.requesterAddress ?? 'N/A'));

    final listingType = listing.listingType.toLowerCase();
    if (listingType == 'property' ||
        listingType == 'rent' ||
        listingType == 'pg_hostel') {
      details.add(_buildDetailRow(Icons.group_work_outlined, 'Caste',
          buyerRequest.requesterCaste ?? 'N/A'));
      details.add(_buildDetailRow(Icons.temple_hindu_outlined, 'Religion',
          buyerRequest.requesterReligion ?? 'N/A'));
      details.add(_buildDetailRow(Icons.flag_outlined, 'Nationality',
          buyerRequest.requesterNationality ?? 'N/A'));
    }

    if (buyerRequest.numberOfPersons != null) {
      details.add(_buildDetailRow(Icons.groups_outlined, 'Number of Persons',
          buyerRequest.numberOfPersons.toString()));
    }
    if (buyerRequest.details?.isNotEmpty ?? false) {
      details.add(_buildDetailRow(
          Icons.info_outline, "Buyer's Note", buyerRequest.details!));
    }

    return details;
  }

  List<Widget> _buildSellerDetailsForBuyerView(
      Listing listing, BuyerRequest buyerRequest) {
    final details = <Widget>[];

    // Distance
    final distance = _calculateDistance(buyerRequest.latitude,
        buyerRequest.longitude, listing.latitude, listing.longitude);
    if (distance >= 0) {
      String distanceText = distance < 1
          ? '${(distance * 1000).toStringAsFixed(0)} m'
          : '${distance.toStringAsFixed(1)} km';
      details.add(_buildDetailRow(
          Icons.social_distance_outlined, 'Distance', '$distanceText away'));
    }

    details.add(_buildDetailRow(
        Icons.person_outline, 'Contact Name', listing.sellerName));
    details.add(_buildClickablePhoneRow(
        Icons.phone_outlined, 'Mobile', listing.sellerMobile));
    details.add(_buildDetailRow(
        Icons.home_outlined, 'Address', listing.sellerAddress ?? 'N/A'));

    final listingType = listing.listingType.toLowerCase();
    if (listingType == 'property' ||
        listingType == 'rent' ||
        listingType == 'pg_hostel') {
      details.add(_buildDetailRow(
          Icons.group_work_outlined, 'Caste', listing.sellerCaste ?? 'N/A'));
      details.add(_buildDetailRow(Icons.temple_hindu_outlined, 'Religion',
          listing.sellerReligion ?? 'N/A'));
      details.add(_buildDetailRow(Icons.flag_outlined, 'Nationality',
          listing.sellerNationality ?? 'N/A'));
    }

    return details;
  }

  List<Widget> _buildRequesterDetails(BuyerRequest request, Listing listing) {
    final details = <Widget>[];

    final distance = _calculateDistance(request.latitude, request.longitude,
        listing.latitude, listing.longitude);
    if (distance >= 0) {
      String distanceText = distance < 1
          ? '${(distance * 1000).toStringAsFixed(0)} m'
          : '${distance.toStringAsFixed(1)} km';
      details.add(_buildDetailRow(
          Icons.social_distance_outlined, 'Distance', '$distanceText away'));
    }

    details.add(_buildDetailRow(
        Icons.person_outline, 'Contact Name', request.requesterName));

    details.add(_buildClickablePhoneRow(
        Icons.phone_outlined, 'Mobile', request.requesterMobile));

    details.add(_buildDetailRow(
        Icons.home_outlined, 'Address', request.requesterAddress ?? 'N/A'));

    final listingType = listing.listingType.toLowerCase();
    if (listingType == 'property' ||
        listingType == 'rent' ||
        listingType == 'pg/hostel') {
      details.add(_buildDetailRow(Icons.group_work_outlined, 'Caste',
          request.requesterCaste ?? 'N/A'));
      details.add(_buildDetailRow(Icons.temple_hindu_outlined, 'Religion',
          request.requesterReligion ?? 'N/A'));
      details.add(_buildDetailRow(Icons.flag_outlined, 'Nationality',
          request.requesterNationality ?? 'N/A'));
    }

    if (request.requestType == 'rent' || request.requestType == 'pg/hostel') {
      if (request.numberOfPersons != null) {
        details.add(_buildDetailRow(Icons.groups_outlined, 'Number of Persons',
            request.numberOfPersons.toString()));
      }
    }
    if (request.details?.isNotEmpty ?? false) {
      details.add(_buildDetailRow(
          Icons.info_outline, "Buyer's Note", request.details!));
    }
    return details;
  }

  List<Widget> _buildItemSpecifics(Listing listing,
      {VoidCallback? onMapIconTap}) {
    List<Widget> details = [];

    if (listing.address.isNotEmpty &&
        listing.address != 'No address provided') {
      details.add(_AddressDetailRow(
        address: listing.address,
        showMapIcon: onMapIconTap != null,
        onMapIconTap: onMapIconTap,
      ));
    }

    final int initialDetailsCount = details.length;

    switch (listing.listingType.toLowerCase()) {
      case 'property':
      case 'rent':
      case 'pg_hostel':
        if (listing.listingType.isNotEmpty) {
          details.add(_buildDetailRow(Icons.type_specimen_outlined,
              'Listing For', listing.listingType.capitalizeFirstLetter()));
        }

        if (listing.propertyType.isNotEmpty) {
          details.add(_buildDetailRow(Icons.business_center_outlined,
              'Property Type', listing.propertyType.capitalizeFirstLetter()));
        }

        if (listing.propertySubType != null &&
            listing.propertySubType!.isNotEmpty) {
          details.add(_buildDetailRow(Icons.category_outlined, 'Sub Type',
              listing.propertySubType!.capitalizeFirstLetter()));
        }

        if (listing.condition != null && listing.condition!.isNotEmpty) {
          details.add(_buildDetailRow(Icons.construction_outlined, 'Condition',
              listing.condition!.capitalizeFirstLetter()));
        }

        if (listing.propertyType.toLowerCase() == 'commercial' &&
            listing.commercialSubtype != null &&
            listing.commercialSubtype!.isNotEmpty) {
          details.add(_buildDetailRow(Icons.store_mall_directory_outlined,
              'Commercial Type', listing.commercialSubtype!));
        }

        if (listing.areaSqft != null && listing.areaSqft! > 0) {
          details.add(_buildDetailRow(Icons.square_foot_outlined, 'Area (sqft)',
              listing.areaSqft.toString()));
        }

        if (listing.areaAcre != null && listing.areaAcre! > 0) {
          details.add(_buildDetailRow(Icons.landscape_outlined, 'Area (acre)',
              listing.areaAcre.toString()));
        }

        if (listing.price != null) {
          String priceLabel = 'Price';
          String priceValue = listing.price.toString();
          final listingTypeLower = listing.listingType.toLowerCase();
          final propertyTypeLower = listing.propertyType.toLowerCase();
          final commercialSubtypeLower =
          listing.commercialSubtype?.toLowerCase();

          if (listingTypeLower == 'rent' || listingTypeLower == 'pg_hostel') {
            priceLabel = 'Rent';
            priceValue = '${listing.price} /month';
          } else if (listingTypeLower == 'property' &&
              propertyTypeLower == 'commercial') {
            if (commercialSubtypeLower == 'land') {
              priceValue = '${listing.price} /acr';
            } else if (commercialSubtypeLower == 'plot') {
              priceValue = '${listing.price} /sqft';
            }
          }

          details.add(_buildDetailRow(
            Icons.currency_rupee_outlined,
            priceLabel,
            priceValue,
          ));
        }
        break;

      case 'vehicle':
        if (listing.vehicleBrand != null && listing.vehicleBrand!.isNotEmpty) {
          details.add(_buildDetailRow(
              Icons.label_important_outline, 'Brand', listing.vehicleBrand!));
        }
        if (listing.vehicleCompany != null &&
            listing.vehicleCompany!.isNotEmpty) {
          details.add(_buildDetailRow(
              Icons.directions_car_outlined, 'Model', listing.vehicleCompany!));
        }
        if (listing.modelYear != null) {
          details.add(_buildDetailRow(Icons.calendar_today_outlined, 'Year',
              listing.modelYear.toString()));
        }
        if (listing.kmsDriven != null) {
          details.add(_buildDetailRow(
              Icons.speed_outlined, 'KM Driven', listing.kmsDriven.toString()));
        }
        if (listing.fuelType != null && listing.fuelType!.isNotEmpty) {
          details.add(_buildDetailRow(Icons.local_gas_station_outlined,
              'Fuel Type', listing.fuelType!));
        }
        if (listing.vehicleNumber != null &&
            listing.vehicleNumber!.isNotEmpty) {
          details.add(_buildDetailRow(
              Icons.pin_outlined, 'Reg. Number', listing.vehicleNumber!));
        }
        if (listing.ownerNumber != null && listing.ownerNumber!.isNotEmpty) {
          details.add(_buildDetailRow(
              Icons.looks_one_outlined, 'Ownership', listing.ownerNumber!));
        }
        if (listing.price != null) {
          details.add(_buildDetailRow(Icons.currency_rupee_outlined, 'Price',
              listing.price.toString()));
        }
        break;

      case 'animal':
        details.add(_buildDetailRow(
            Icons.pets_outlined, 'Type Of Animal', listing.propertyType));
        if (listing.animalAge != null) {
          details.add(_buildDetailRow(
              Icons.cake_outlined, 'Age', '${listing.animalAge} years'));
        }
        if (listing.color != null && listing.color!.isNotEmpty) {
          details.add(_buildDetailRow(
              Icons.color_lens_outlined, 'Color', listing.color!));
        }
        if (listing.price != null) {
          details.add(_buildDetailRow(Icons.currency_rupee_outlined, 'Price',
              listing.price.toString()));
        }
        break;
    }

    if (details.length == initialDetailsCount) {
      details
          .add(_buildDetailRow(Icons.info_outline, "Details", "Not specified"));
    }

    return details;
  }

  Widget _buildSection({required String title, required List<Widget> content}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader(title),
          const SizedBox(height: 12),
          ...content,
        ],
      ),
    );
  }

  Widget _buildBaseCard({required Widget child}) => Card(
    clipBehavior: Clip.antiAlias,
    elevation: 2,
    shadowColor: Colors.black.withOpacity(0.05),
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 16.0),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: child,
  );

  Widget _buildCardActions({
    required String positiveText,
    required String negativeText,
    required VoidCallback onPositive,
    required VoidCallback onNegative,
    Color? positiveColor,
  }) =>
      Padding(
          padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(
                onPressed: onNegative,
                child: Text(negativeText, style: GoogleFonts.poppins())),
            const SizedBox(width: 8),
            FilledButton(
                onPressed: onPositive,
                style: FilledButton.styleFrom(
                    backgroundColor: positiveColor ?? primaryColor),
                child: Text(positiveText, style: GoogleFonts.poppins()))
          ]));

  Widget _buildGroupHeader(String title) => Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 10.0, top: 8.0),
      child: Text(title,
          style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800)));

  Widget _buildStatusBadge(String text, {bool isError = false}) {
    final theme = Theme.of(context);
    final color = isError ? theme.colorScheme.error : primaryColor;
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8)),
        child: Text(text,
            style: GoogleFonts.poppins(
                color: color, fontWeight: FontWeight.w600, fontSize: 11)));
  }

  Widget _buildSectionHeader(String title) => Text(title,
      style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.onSurface));

  IconData _getIconForListing(Listing listing) {
    switch (listing.listingType.toLowerCase()) {
      case 'property':
      case 'rent':
      case 'pg/hostel':
        switch (listing.propertyType.toLowerCase()) {
          case 'pg/hostel':
            return Icons.night_shelter_outlined;
          case 'rent':
          case 'residential':
            return Icons.home_work_outlined;
          case 'commercial':
            return Icons.store_mall_directory_outlined;
          default:
            return Icons.villa_outlined;
        }
      case 'vehicle':
        return Icons.directions_car_outlined;
      case 'animal':
        return Icons.pets_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Widget _buildCardHeader({
    Widget? leadingWidget,
    IconData? icon,
    Color? iconBgColor,
    Color? iconColor,
    required String title,
    required String subtitle,
    Widget? badge,
  }) {
    assert(leadingWidget != null || icon != null,
    'Must provide either a leadingWidget or an icon.');

    final titleText = Text(
      title,
      style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    final subtitleText = Text(
      subtitle,
      style: GoogleFonts.poppins(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );

    final List<Widget> contentChildren;
    if (leadingWidget != null) {
      contentChildren = [
        titleText,
        const SizedBox(height: 4),
        subtitleText,
        if (badge != null) ...[
          const SizedBox(height: 8),
          badge,
        ],
      ];
    } else {
      contentChildren = [
        Row(
          children: [
            Expanded(child: titleText),
            if (badge != null) ...[const SizedBox(width: 8), badge],
          ],
        ),
        const SizedBox(height: 4),
        subtitleText,
      ];
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        leadingWidget ??
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: contentChildren,
          ),
        ),
      ],
    );
  }

  Widget _buildClickablePhoneRow(
      IconData icon, String label, String? phoneNumber) {
    if (phoneNumber.isEmptyOrNull) {
      return _buildDetailRow(icon, label, 'N/A');
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, color: primaryColor, size: 20),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: GoogleFonts.poppins(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: InkWell(
              onTap: () => _dialNumber(phoneNumber),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        phoneNumber!,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          color: primaryColor,
                        ),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.phone_in_talk_outlined,
                      color: primaryColor,
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) => Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: primaryColor, size: 20),
        const SizedBox(width: 16),
        Expanded(
            flex: 2,
            child: Text(label,
                style: GoogleFonts.poppins(
                    color: Theme.of(context).colorScheme.onSurfaceVariant))),
        const SizedBox(width: 8),
        Expanded(
            flex: 3,
            child: Text(value,
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                maxLines: 2)),
      ]));

  Widget _buildEmptyState(
      {required IconData icon,
        required String title,
        required String message}) =>
      Center(
          child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, size: 64, color: primaryColor.withOpacity(0.7)),
                    const SizedBox(height: 24),
                    Text(title,
                        style: GoogleFonts.poppins(
                            fontSize: 22, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(message,
                        style: GoogleFonts.poppins(
                            fontSize: 16,
                            color:
                            Theme.of(context).colorScheme.onSurfaceVariant),
                        textAlign: TextAlign.center),
                  ])));
}

// --- CARD WIDGET FOR THE BUYER TAB (WITH DISTANCE) ---
class _BuyerMatchCard extends StatelessWidget {
  final Listing listing;
  final VoidCallback onSendInquiry;
  final String? distanceText; // e.g. “2.3 km away”
  final String? buyerAddress;

  const _BuyerMatchCard({
    required this.listing,
    required this.onSendInquiry,
    this.distanceText,
    this.buyerAddress,
  });

  Future<void> _dialNumber(String? phoneNumber) async {
    if (phoneNumber.isEmptyOrNull) {
      toast('Contact number is not available.');
      return;
    }
    final Uri dialUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      if (await canLaunchUrl(dialUri)) {
        await launchUrl(dialUri);
      } else {
        toast('Could not open the dialer.');
      }
    } catch (e) {
      toast('An error occurred: ${e.toString()}', bgColor: Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    String title =
        '${listing.listingType.capitalizeFirstLetter()} - ${listing.propertyType.capitalizeFirstLetter()}';
    if (listing.propertySubType != null && listing.propertySubType!.isNotEmpty) {
      title =
      '${listing.propertyType.capitalizeFirstLetter()} ${listing.propertySubType!.capitalizeFirstLetter()}';
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: Colors.black.withOpacity(0.05),
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 16.0),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: _buildCardHeader(
              context: context,
              icon: _getIconForListing(listing),
              title: title,
              subtitle: listing.address,
            ),
          ),
          _CardImageGallery(listing: listing),
          _buildDetailsSection(context),
          const Divider(height: 1, indent: 16, endIndent: 16),
        ],
      ),
    );
  }

  Widget _buildDetailsSection(BuildContext context) {
    final listing = this.listing;
    final type = listing.listingType.toLowerCase();
    final details = <Widget>[];
    String pretty(String? s) => (s ?? '').trim().capitalizeFirstLetter();

    // DISTANCE (Property ↔ Buyer request)
    if (distanceText != null) {
      details.add(
        Row(
          children: [
            const Icon(Icons.social_distance_outlined,
                size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                distanceText.toString(),
                style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
      details.add(const SizedBox(height: 10));
    }

    // PROPERTY ADDRESS
    if (listing.address.isNotEmpty &&
        listing.address != 'No address provided') {
      details.add(Row(
        children: [
          const Icon(Icons.location_on_outlined,
              size: 18, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              listing.address,
              style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ));
      details.add(const SizedBox(height: 10));
    }

    // PROPERTY / RENT / PG
    if (type == 'property' || type == 'rent' || type == 'pg_hostel') {
      if (listing.listingType.isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.type_specimen_outlined,
            'Listing For', listing.listingType.capitalizeFirstLetter()));
      }

      if (listing.propertyType.isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.business_center_outlined,
            'Property Type', listing.propertyType.capitalizeFirstLetter()));
      }

      if ((listing.propertySubType ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.category_outlined,
            'Sub Type', listing.propertySubType!.capitalizeFirstLetter()));
      }

      if ((listing.condition ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.construction_outlined,
            'Condition', listing.condition!.capitalizeFirstLetter()));
      }

      if (listing.propertyType.toLowerCase() == 'commercial' &&
          (listing.commercialSubtype ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.store_mall_directory_outlined,
            'Commercial Type', listing.commercialSubtype!));
      }

      if (listing.areaSqft != null && listing.areaSqft! > 0) {
        details.add(_buildDetailRow(context, Icons.square_foot_outlined,
            'Area (sqft)', listing.areaSqft.toString()));
      }

      if (listing.areaAcre != null && listing.areaAcre! > 0) {
        details.add(_buildDetailRow(context, Icons.landscape_outlined,
            'Area (acre)', listing.areaAcre.toString()));
      }

      if (listing.price != null) {
        String priceLabel = 'Price';
        String priceValue = '₹ ${listing.price}';
        final listingTypeLower = listing.listingType.toLowerCase();
        final propertyTypeLower = listing.propertyType.toLowerCase();
        final commercialSubtypeLower = listing.commercialSubtype?.toLowerCase();

        if (listingTypeLower == 'rent' || listingTypeLower == 'pg_hostel') {
          priceLabel = 'Rent';
          priceValue = '₹ ${listing.price} /month';
        } else if (listingTypeLower == 'property' &&
            propertyTypeLower == 'commercial') {
          if (commercialSubtypeLower == 'land') {
            priceValue = '₹ ${listing.price} /acr';
          } else if (commercialSubtypeLower == 'plot') {
            priceValue = '₹ ${listing.price} /sqft';
          }
        }

        details.add(_buildDetailRow(
            context, Icons.currency_rupee_outlined, priceLabel, priceValue));
      }
    }

    // VEHICLE
    else if (type == 'vehicle') {
      if ((listing.vehicleBrand ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.label_important_outline,
            'Brand', pretty(listing.vehicleBrand)));
      }
      if ((listing.vehicleCompany ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.directions_car_outlined,
            'Model', pretty(listing.vehicleCompany)));
      }
      if (listing.modelYear != null) {
        details.add(_buildDetailRow(context, Icons.calendar_today_outlined,
            'Year', listing.modelYear.toString()));
      }
      if (listing.kmsDriven != null) {
        details.add(_buildDetailRow(context, Icons.speed_outlined, 'KM Driven',
            listing.kmsDriven.toString()));
      }
      if ((listing.fuelType ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.local_gas_station_outlined,
            'Fuel Type', pretty(listing.fuelType)));
      }
      if ((listing.vehicleNumber ?? '').isNotEmpty) {
        details.add(_buildDetailRow(
            context, Icons.pin_outlined, 'Reg. Number', listing.vehicleNumber!));
      }
      if ((listing.ownerNumber ?? '').isNotEmpty) {
        details.add(_buildDetailRow(context, Icons.looks_one_outlined,
            'Ownership', listing.ownerNumber!));
      }
      if (listing.price != null) {
        details.add(_buildDetailRow(
            context, Icons.currency_rupee_outlined, 'Price', '₹ ${listing.price}'));
      }
    }

    // ANIMAL
    else if (type == 'animal') {
      details.add(_buildDetailRow(context, Icons.pets_outlined, 'Type Of Animal',
          pretty(listing.propertyType)));
      if (listing.animalAge != null) {
        details.add(_buildDetailRow(
            context, Icons.cake_outlined, 'Age', '${listing.animalAge} years'));
      }
      if ((listing.color ?? '').isNotEmpty) {
        details.add(_buildDetailRow(
            context, Icons.color_lens_outlined, 'Color', pretty(listing.color)));
      }
      if (listing.price != null) {
        details.add(_buildDetailRow(
            context, Icons.currency_rupee_outlined, 'Price', '₹ ${listing.price}'));
      }
    }

    if (details.isEmpty) {
      details.add(_buildDetailRow(
          context, Icons.info_outline, 'Details', 'Not specified'));
    }

    // SELLER DETAILS
    final sellerDetails = <Widget>[];

    if ((listing.sellerName ?? '').isNotEmpty) {
      sellerDetails.add(_buildDetailRow(
          context, Icons.person_outline, 'Seller Name', listing.sellerName!));
    }

    if ((listing.sellerMobile ?? '').isNotEmpty) {
      sellerDetails.add(
        _buildDetailRow(
          context,
          Icons.phone_outlined,
          'Mobile',
          listing.sellerMobile!,
        ),
      );
    }

    if ((listing.sellerAddress ?? '').isNotEmpty) {
      sellerDetails.add(_buildDetailRow(
          context, Icons.home_outlined, 'Address', listing.sellerAddress!));
    }

    if ((listing.sellerCaste ?? '').isNotEmpty) {
      sellerDetails.add(_buildDetailRow(
          context, Icons.group_work_outlined, 'Caste', listing.sellerCaste!));
    }

    if ((listing.sellerReligion ?? '').isNotEmpty) {
      sellerDetails.add(_buildDetailRow(
          context, Icons.temple_hindu_outlined, 'Religion', listing.sellerReligion!));
    }

    if ((listing.sellerNationality ?? '').isNotEmpty) {
      sellerDetails.add(_buildDetailRow(context, Icons.flag_outlined,
          'Nationality', listing.sellerNationality!));
    }

    if ((listing.description ?? '').isNotEmpty) {
      sellerDetails.add(
        _buildDetailRow(
          context,
          Icons.description_outlined,
          'Description',
          listing.description!,
        ),
      );
    }

    // Optional: show buyer request address if passed
    if (buyerAddress != null && buyerAddress!.trim().isNotEmpty) {
      sellerDetails.add(
        _buildDetailRow(
          context,
          Icons.my_location_outlined,
          'Your Request Location',
          buyerAddress!,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            type == 'vehicle'
                ? 'Vehicle Specifics'
                : type == 'animal'
                ? 'Animal Specifics'
                : 'Property Specifics',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ...details,
          const SizedBox(height: 20),
          if (sellerDetails.isNotEmpty) ...[
            Text(
              "Seller Details",
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            ...sellerDetails,
          ],
        ],
      ),
    );
  }

  Widget _buildDetailRow(
      BuildContext context, IconData icon, String label, String value) {
    if (label == 'Mobile' && value.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, color: primaryColor, size: 20),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: GoogleFonts.poppins(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 3,
              child: InkWell(
                onTap: () => _dialNumber(value),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Flexible(
                        child: Text(
                          value,
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            color: primaryColor,
                          ),
                          textAlign: TextAlign.end,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Icon(
                        Icons.phone_in_talk_outlined,
                        color: primaryColor,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: primaryColor, size: 20),
          const SizedBox(width: 16),
          Expanded(
              flex: 2,
              child: Text(label,
                  style: GoogleFonts.poppins(
                      color: Theme.of(context).colorScheme.onSurfaceVariant))),
          const SizedBox(width: 8),
          Expanded(
              flex: 3,
              child: Text(value,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 2)),
        ]));
  }

  IconData _getIconForListing(Listing listing) {
    switch (listing.listingType.toLowerCase()) {
      case 'property':
      case 'rent':
      case 'pg/hostel':
        return Icons.home_work_outlined;
      case 'vehicle':
        return Icons.directions_car_outlined;
      case 'animal':
        return Icons.pets_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Widget _buildCardHeader(
      {required BuildContext context,
        required IconData icon,
        required String title,
        required String subtitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.1), shape: BoxShape.circle),
          child: Icon(icon, color: primaryColor, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.w600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }
}

class _AddressDetailRow extends StatefulWidget {
  final String address;
  final bool showMapIcon;
  final VoidCallback? onMapIconTap;

  const _AddressDetailRow({
    required this.address,
    this.showMapIcon = false,
    this.onMapIconTap,
  });

  @override
  _AddressDetailRowState createState() => _AddressDetailRowState();
}

class _AddressDetailRowState extends State<_AddressDetailRow> {
  bool _isExpanded = false;
  bool _isLongAddress = false;

  @override
  void initState() {
    super.initState();
    _isLongAddress = widget.address.length > 50;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final showMoreStyle = GoogleFonts.poppins(
        color: primaryColor, fontWeight: FontWeight.w600, fontSize: 13);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.location_on_outlined, color: primaryColor, size: 20),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: Text('Location',
                style:
                GoogleFonts.poppins(color: colorScheme.onSurfaceVariant)),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.showMapIcon)
                      Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: InkWell(
                          onTap: widget.onMapIconTap,
                          borderRadius: BorderRadius.circular(20),
                          child: Icon(Icons.map_outlined,
                              color: primaryColor, size: 20),
                        ),
                      ),
                    Expanded(
                      child: Text(
                        widget.address,
                        textAlign: TextAlign.end,
                        maxLines: _isExpanded ? 10 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
                if (_isLongAddress) ...[
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      text: _isExpanded ? 'Show Less' : 'Show More',
                      style: showMoreStyle,
                      recognizer: TapGestureRecognizer()
                        ..onTap = () {
                          setState(() {
                            _isExpanded = !_isExpanded;
                          });
                        },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CardImageGallery extends StatefulWidget {
  final Listing listing;
  const _CardImageGallery({required this.listing});

  @override
  State<_CardImageGallery> createState() => _CardImageGalleryState();
}

class _CardImageGalleryState extends State<_CardImageGallery> {
  int _selectedIndex = 0;
  List<String> _imageUrls = [];

  @override
  void initState() {
    super.initState();
    _loadImages();
  }

  void _loadImages() {
    if (widget.listing.images?.isNotEmpty ?? false) {
      if (mounted) {
        setState(() {
          _imageUrls = widget.listing.images!
              .map((relativePath) => '$BASE_IMAGE_URL$relativePath')
              .toList();
        });
      }
    }
  }

  Widget _buildShimmerPlaceholder() {
    return Shimmer.fromColors(
      baseColor: Colors.grey.shade300,
      highlightColor: Colors.grey.shade100,
      child: Container(
        color: Colors.white,
        width: double.infinity,
        height: double.infinity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_imageUrls.isEmpty) {
      return Container(
        height: 180,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
            child: Icon(Icons.image_not_supported_outlined,
                color: Colors.grey.shade400, size: 48)),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FullScreenImageViewer(
                    imageProvider:
                    CachedNetworkImageProvider(_imageUrls[_selectedIndex]),
                    heroTag:
                    'gallery_image_${widget.listing.id}_${_imageUrls[_selectedIndex]}',
                  ),
                ),
              );
            },
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Hero(
                  tag:
                  'gallery_image_${widget.listing.id}_${_imageUrls[_selectedIndex]}',
                  child: CachedNetworkImage(
                    imageUrl: _imageUrls[_selectedIndex],
                    fit: BoxFit.cover,
                    placeholder: (context, url) => _buildShimmerPlaceholder(),
                    errorWidget: (context, url, error) => Container(
                      color: Colors.grey.shade200,
                      child: const Icon(Icons.broken_image_outlined,
                          color: Colors.grey),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_imageUrls.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: _imageUrls.asMap().entries.take(4).map((entry) {
                  int index = entry.key;
                  String imageUrl = entry.value;
                  bool isSelected = _selectedIndex == index;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedIndex = index;
                      });
                    },
                    child: Container(
                      width: 60,
                      height: 60,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? primaryColor : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              _buildShimmerPlaceholder(),
                          errorWidget: (context, url, error) => Container(
                            color: Colors.grey.shade200,
                            child: const Icon(Icons.broken_image_outlined,
                                color: Colors.grey),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
