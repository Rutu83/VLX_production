// lib/screens/my_properties_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:vlx_property/main.dart';
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/screens/dashboard/edit_listings/edit_pg_hostel_listing_screen.dart';
import 'package:vlx_property/screens/dashboard/edit_listings/edit_property_listing_screen.dart';
import 'package:vlx_property/screens/dashboard/edit_listings/edit_rental_listing_screen.dart';
import 'package:vlx_property/screens/dashboard/edit_listings/edit_vehicle_listing_screen.dart';
import 'package:vlx_property/screens/dashboard/edit_requests/edit_property_request_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/property_detail_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/request_detail_screen.dart';
import 'package:vlx_property/utils/colors.dart';

const String BASE_IMAGE_URL = 'https://propertyvlx.in/storage/app/public/';

class MyPropertiesScreen extends StatefulWidget {
  const MyPropertiesScreen({super.key});
  @override
  State<MyPropertiesScreen> createState() => _MyPropertiesScreenState();
}

class _MyPropertiesScreenState extends State<MyPropertiesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  bool _isLoading = true;
  List<Listing> _myListings = [];
  List<BuyerRequest> _myRequests = [];

  final Color scaffoldBackgroundColor = Colors.grey.shade100;
  final Color cardColor = Colors.white;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchAllData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // --- DATA FETCHING & ACTIONS (Unchanged) ---
  Future<void> _fetchAllData() async {
    if (!appStore.isLoggedIn || appStore.token.isEmptyOrNull) {
      toast("Your session has expired. Please log in again.",
          bgColor: Colors.red);
      setState(() => _isLoading = false);
      return;
    }
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([getMyListings(), getMyRequests()]);
      if (mounted) {
        setState(() {
          _myListings = results[0] as List<Listing>;
          _myRequests = results[1] as List<BuyerRequest>;
        });
      }
    } catch (e) {
      if (mounted) {
        toast('Failed to load data: ${e.toString()}', bgColor: Colors.red);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteListing(int listingId) async {
    showConfirmDialogCustom(
      context,
      title: "Delete Listing",
      subTitle: "Are you sure you want to permanently delete this listing?",
      positiveText: "Delete",
      negativeText: "Cancel",
      onAccept: (context) async {
        setState(() => _isLoading = true);
        try {
          await deleteListing(listingId);
          toast("Listing deleted successfully", bgColor: Colors.green);
          setState(() {
            _myListings.removeWhere((listing) => listing.id == listingId);
          });
        } catch (e) {
          toast("Failed to delete: ${e.toString()}", bgColor: Colors.red);
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      },
    );
  }

  Future<void> _deleteRequest(int requestId) async {
    showConfirmDialogCustom(
      context,
      title: "Delete Request",
      subTitle: "Are you sure you want to permanently delete this request?",
      positiveText: "Delete",
      negativeText: "Cancel",
      onAccept: (context) async {
        setState(() => _isLoading = true);
        try {
          await deleteRequest(requestId);
          toast("Request deleted successfully", bgColor: Colors.green);
          setState(() {
            _myRequests.removeWhere((request) => request.id == requestId);
          });
        } catch (e) {
          toast("Failed to delete: ${e.toString()}", bgColor: Colors.red);
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      },
    );
  }

  void _navigateToEditScreen(Listing item) {
    Widget? editScreen;
    switch (item.listingType) {
      case 'property':
        editScreen = EditPropertyListingScreen(listing: item);
        break;
      case 'rent':
        editScreen = EditRentalListingScreen(listing: item);
        break;
      case 'pg_hostel':
        editScreen = EditPgHostelListingScreen(listing: item);
        break;
      case 'vehicle':
        editScreen = EditVehicleListingScreen(listing: item);
        break;
      default:
        toast("Editing for this listing type is not available yet.");
        break;
    }

    if (editScreen != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => editScreen!))
          .then((result) {
        if (result == true) {
          _fetchAllData();
        }
      });
    }
  }

  void _navigateToEditRequestScreen(BuyerRequest item) {
    Widget? editScreen;
    switch (item.requestType) {
      case 'vehicle_request':
      case 'property':
        editScreen = EditPropertyRequestScreen(request: item);
        break;
      default:
        toast("Editing for this request type is not available yet.");
        break;
    }
    if (editScreen != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => editScreen!))
          .then((result) {
        if (result == true) {
          _fetchAllData();
        }
      });
    }
  }

  // --- HELPER FUNCTION (Unchanged) ---
  String _formatString(String? text) {
    if (text == null || text.isEmpty) return 'N/A';
    return text.replaceAll('_', ' ').capitalizeEachWord();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('My Dashboard',
            style: GoogleFonts.poppins(
                color: Colors.black87, fontWeight: FontWeight.bold)),
        backgroundColor: cardColor,
        elevation: 1,
        surfaceTintColor: cardColor,
        shadowColor: Colors.black.withOpacity(0.1),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primaryColor,
          labelColor: primaryColor,
          unselectedLabelColor: Colors.grey.shade600,
          labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          unselectedLabelStyle: GoogleFonts.poppins(),
          tabs: const [
            Tab(text: 'My Listings'),
            Tab(text: 'My Requests'),
          ],
        ),
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: primaryColor))
          : TabBarView(
              controller: _tabController,
              children: [
                _buildTabContent(
                  items: _myListings,
                  itemBuilder: (item) => _buildListingCard(item as Listing),
                  emptyIcon: Icons.add_home_work_outlined,
                  emptyTitle: "No Listings Found",
                  emptyMessage: "You haven't posted any listings yet.",
                ),
                _buildTabContent(
                  items: _myRequests,
                  itemBuilder: (item) =>
                      _buildRequestCard(item as BuyerRequest),
                  emptyIcon: Icons.playlist_add_check_rounded,
                  emptyTitle: "No Requests Found",
                  emptyMessage: "You haven't created any buyer requests yet.",
                ),
              ],
            ),
    );
  }

  // --- UNIVERSAL TAB BUILDER (Unchanged) ---
  Widget _buildTabContent<T>({
    required List<T> items,
    required Widget Function(T) itemBuilder,
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptyMessage,
  }) {
    if (items.isEmpty) {
      return _buildEmptyState(
          icon: emptyIcon, title: emptyTitle, message: emptyMessage);
    }
    return RefreshIndicator(
      onRefresh: _fetchAllData,
      color: primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
        itemCount: items.length,
        itemBuilder: (context, index) => Padding(
            padding: const EdgeInsets.only(bottom: 16.0),
            child: itemBuilder(items[index])),
      ),
    );
  }

  // --- CARD BUILDERS ---

  Widget _buildListingCard(Listing item) {
    // MODIFIED: Edit button is now hidden if status is sold/rented OR if there are matches.
    final bool isEditable =
        !(item.status == 'sold' || item.status == 'rented') &&
            (item.matchesCount ?? 0) == 0;

    return Card(
      elevation: 3,
      color: cardColor,
      shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: _buildCardImage(item),
          ),
          _buildCardContent(item, isEditable),
        ],
      ),
    );
  }

  Widget _buildRequestCard(BuyerRequest item) {
    final (statusText, statusColor, statusIcon) =
        _getStatusLook('request', item.matchesCount);
    final bool isEditable = item.status != 'closed';

    return Card(
      elevation: 2,
      color: cardColor,
      shadowColor: Colors.black.withOpacity(0.05),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCardHeader(
              title: _getFormattedRequestTitle(item),
              subtitle: statusText,
              icon: statusIcon,
              iconBgColor: statusColor.withOpacity(0.1),
              iconColor: statusColor,
            ),
            const Divider(height: 24, thickness: 0.5),
            ..._buildRequestSummary(item),
            _buildActionButtons(
              primaryButtonText: "View Details",
              onPrimary: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => RequestDetailScreen(request: item),
                ),
              ),
              onEdit:
                  isEditable ? () => _navigateToEditRequestScreen(item) : null,
              onDelete: () => _deleteRequest(item.id),
            ),
          ],
        ),
      ),
    );
  }

  // --- HELPER WIDGETS FOR CARD DESIGN (Unchanged) ---

  Widget _buildCardImage(Listing item) {
    final relativeImagePath =
        item.images?.isNotEmpty == true ? item.images!.first : null;

    if (relativeImagePath != null && relativeImagePath.isNotEmpty) {
      final fullImageUrl = BASE_IMAGE_URL + relativeImagePath;

      return Image.network(
        fullImageUrl,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
              child: CircularProgressIndicator(
                  strokeWidth: 2,
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded /
                          loadingProgress.expectedTotalBytes!
                      : null));
        },
        errorBuilder: (context, error, stackTrace) {
          print("Error loading image: $fullImageUrl, Error: $error");
          return _buildPlaceholderIcon();
        },
      );
    }
    return _buildPlaceholderIcon();
  }

  Widget _buildPlaceholderIcon() {
    return Container(
      color: Colors.grey.shade200,
      child: Center(
        child: Icon(Icons.real_estate_agent_outlined,
            size: 40, color: Colors.grey.shade400),
      ),
    );
  }

  Widget _buildCardContent(Listing item, bool isEditable) {
    final (title, subtitle) = _getFormattedTitleAndSubtitle(item);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12.0, 12.0, 12.0, 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatusChip(item),
              const SizedBox(height: 8),
              Text(
                title,
                style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2.0),
                  child: Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              const Divider(height: 20, thickness: 0.5),
              _buildListingDetails(item),
            ],
          ),
          const SizedBox(height: 8),
          _buildActionButtons(
            primaryButtonText: "View Details",
            onPrimary: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => PropertyDetailScreen(listing: item))),
            onEdit: isEditable ? () => _navigateToEditScreen(item) : null,
            onDelete: () => _deleteListing(item.id),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(Listing item) {
    final (statusText, statusColor, statusIcon) =
        _getStatusLook(item.status, item.matchesCount);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(statusIcon, color: statusColor, size: 14),
          const SizedBox(width: 6),
          Text(
            statusText,
            style: GoogleFonts.poppins(
                color: statusColor, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  Widget _buildListingDetails(Listing item) {
    final formatCurrency =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹ ', decimalDigits: 0);
    List<Widget> details = [];

    bool isCommercialOrResidential = (item.propertyType == 'commercial' ||
        item.propertyType == 'residential');
    double priceInput = item.price ?? 0;
    double area = item.areaAcre?.toDouble() ?? 0;
    String priceText;

    if (isCommercialOrResidential && area > 0 && priceInput > 0) {
      double pricePerSqft = priceInput;
      double totalPrice = pricePerSqft * area;

      priceText =
          "${formatCurrency.format(totalPrice)} (@ ${formatCurrency.format(pricePerSqft)}/sqft)";
    } else {
      priceText = formatCurrency.format(priceInput);
    }
    details.add(_buildSummaryRow(Icons.currency_rupee_rounded, priceText));

    if (area > 0) {
      details.add(
          _buildSummaryRow(Icons.square_foot_rounded, "${area.toInt()} sqft"));
    }

    if (item.address != null && item.address!.isNotEmpty) {
      details.add(_buildSummaryRow(Icons.location_on_outlined, item.address!,
          maxLines: 1));
    }

    return Column(children: details);
  }

  List<Widget> _buildRequestSummary(BuyerRequest item) {
    List<Widget> details = [];

    // Only add the details row if `item.details` is not null and not empty.
    if (item.details != null && item.details!.isNotEmpty) {
      details.add(_buildSummaryRow(Icons.category_outlined, item.details!));
    }

    // This part remains the same, as it already checks for a valid address.
    if (item.address != null && item.address!.isNotEmpty) {
      details.add(_buildSummaryRow(Icons.location_on_outlined, item.address!));
    }
    return details;
  }

  Widget _buildSummaryRow(IconData icon, String value, {int maxLines = 2}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: primaryColor, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              value,
              style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: Colors.black87,
                  fontWeight: FontWeight.w500),
              maxLines: maxLines,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardHeader({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconBgColor,
    required Color iconColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
            radius: 22,
            backgroundColor: iconBgColor,
            child: Icon(icon, color: iconColor, size: 22)),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: iconColor,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActionButtons({
    required String primaryButtonText,
    VoidCallback? onPrimary,
    VoidCallback? onEdit,
    VoidCallback? onDelete,
  }) {
    final theme = Theme.of(context);
    final secondaryButtonStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: Colors.grey.shade300),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 8.0),
      child: Row(
        children: [
          if (onPrimary != null)
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: onPrimary,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
                child: Text("Details",
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ),
          if (onEdit != null) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: OutlinedButton(
                onPressed: onEdit,
                style: secondaryButtonStyle,
                child: const Icon(Icons.edit_outlined,
                    size: 18, color: Colors.black54),
              ),
            ),
          ],
          if (onDelete != null) ...[
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: OutlinedButton(
                onPressed: onDelete,
                style: secondaryButtonStyle,
                child: Icon(Icons.delete_outline,
                    size: 18, color: theme.colorScheme.error),
              ),
            ),
          ]
        ],
      ),
    );
  }

  Widget _buildEmptyState(
      {required IconData icon,
      required String title,
      required String message}) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: primaryColor.withOpacity(0.8)),
            const SizedBox(height: 16),
            Text(title,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: Colors.grey.shade600),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  (String, Color, IconData) _getStatusLook(String? status, int? matchesCount) {
    final Color approvedColor = Colors.green.shade600;
    final Color pendingColor = Colors.orange.shade700;
    if ((matchesCount ?? 0) > 0) {
      return (
        "$matchesCount ${matchesCount == 1 ? 'Match' : 'Matches'}",
        approvedColor,
        Icons.sync_alt_rounded
      );
    }
    switch (status?.toLowerCase()) {
      case 'approved':
        return ("Approved", approvedColor, Icons.check_circle_outline);
      case 'pending':
        return ("Pending", pendingColor, Icons.hourglass_top_rounded);
      case 'sold':
      case 'rented':
        return (_formatString(status), primaryColor, Icons.done_all_rounded);
      case 'rejected':
      case 'closed':
        return (
          _formatString(status),
          Theme.of(context).colorScheme.error,
          Icons.cancel_outlined
        );
      default:
        return (
          _formatString(status),
          Colors.grey.shade600,
          Icons.info_outline
        );
    }
  }

  (String, String) _getFormattedTitleAndSubtitle(Listing item) {
    String title = 'Unknown Listing';
    String subtitle = '';

    switch (item.listingType) {
      case 'property':
        title = _formatString(item.propertyType);
        subtitle = _formatString(item.listingType);
        break;
      case 'rent':
        title = 'For Rent: ${_formatString(item.propertyType)}';
        subtitle = _formatString(item.listingType);
        break;
      case 'pg_hostel':
        title = _formatString(item.propertyType);
        subtitle = "PG / Hostel Listing";
        break;
      case 'vehicle':
        title = item.vehicleBrand ?? 'Vehicle';
        subtitle = item.vehicleCompany ?? '';
        break;
      case 'animal':
        title = _formatString(item.propertyType);
        subtitle = 'Animal Listing';
        break;
      default:
        title = _formatString(item.listingType);
        break;
    }
    return (title, subtitle);
  }

  String _getFormattedRequestTitle(BuyerRequest item) {
    String mainType = _formatString(item.requestType);
    String subType = _formatString(item.subType);

    if (mainType.toLowerCase().contains('request')) {
      return '$mainType: $subType';
    }

    return '$mainType Request: $subType';
  }
}
