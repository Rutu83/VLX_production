import 'package:cached_network_image/cached_network_image.dart'; // <-- Import CachedNetworkImage
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:shimmer/shimmer.dart'; // <-- Import Shimmer
import 'package:vlx_property/model/buyer_request_model.dart';
import 'package:vlx_property/model/list_property.dart';
import 'package:vlx_property/utils/colors.dart';

import '../../../main.dart';
import '../../../network/rest_api.dart';
import '../../../utils/widgets/full_screen_image_viewer.dart';

// --- (MODIFICATION) Define your base image URL as a constant for easy management ---
const String BASE_IMAGE_URL = 'https://propertyvlx.in/storage/app/public/';

class PropertyDetailScreen extends StatefulWidget {
  final Listing listing;
  const PropertyDetailScreen({super.key, required this.listing});

  @override
  State<PropertyDetailScreen> createState() => _PropertyDetailScreenState();
}

class _PropertyDetailScreenState extends State<PropertyDetailScreen> {
  int _selectedImageIndex = 0;
  bool _isLoading = true; // For fetching other data, not images
  List<String> _fullImageUrls =
      []; // Stores the complete, ready-to-use image URLs
  List<Listing> _myListings = [];
  List<BuyerRequest> _myRequests = [];

  @override
  void initState() {
    super.initState();
    // --- (MODIFICATION) Prepare the full image URLs from the API response ---
    if (widget.listing.images != null && widget.listing.images!.isNotEmpty) {
      _fullImageUrls = widget.listing.images!
          .map((imgPath) => '$BASE_IMAGE_URL$imgPath')
          .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final String title = _getTitleForListing(widget.listing);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: Text(
          'Listing Details',
          style: GoogleFonts.poppins(
            color: Colors.black87,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- (MODIFICATION) Replaced static gallery with the new dynamic one ---
            _buildImageGallery(),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTitleAndStatusSection(title),
                  const Divider(height: 32, thickness: 0.5),
                  _buildKeyInfoSection(context),
                  const Divider(height: 32, thickness: 0.5),
                  _buildSectionTitle('Description'),
                  const SizedBox(height: 8),
                  Text(
                    widget.listing.description ?? 'No description provided.',
                    style: GoogleFonts.poppins(
                        fontSize: 15, height: 1.6, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- NEW WIDGETS FOR DYNAMIC IMAGE GALLERY WITH SKELETON LOADER ---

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

  Widget _buildImageGallery() {
    // --- (MODIFICATION) Handle case where there are no images ---
    if (_fullImageUrls.isEmpty) {
      return Container(
        height: 290,
        width: double.infinity,
        color: Colors.grey.shade200,
        child: Center(
          child: Icon(
            Icons.image_not_supported_outlined,
            color: Colors.grey.shade500,
            size: 50,
          ),
        ),
      );
    }

    return Column(
      children: [
        // Main Image Display
        GestureDetector(
          onTap: () {
            // --- (MODIFICATION) Open full screen viewer with the correct dynamic image ---
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FullScreenImageViewer(
                  // Use CachedNetworkImageProvider for dynamic images
                  imageProvider: CachedNetworkImageProvider(
                      _fullImageUrls[_selectedImageIndex]),
                  // Use a dynamic hero tag to avoid conflicts
                  heroTag: '$_selectedImageIndex',
                ),
              ),
            );
          },
          child: Hero(
            // --- (MODIFICATION) Added Hero widget for smooth transition ---
            tag: '$_selectedImageIndex',
            child: CachedNetworkImage(
              imageUrl: _fullImageUrls[_selectedImageIndex],
              height: 290,
              width: double.infinity,
              fit: BoxFit.cover,
              placeholder: (context, url) => _buildShimmerPlaceholder(),
              errorWidget: (context, url, error) => const Icon(
                Icons.error_outline,
                color: Colors.red,
                size: 40,
              ),
            ),
          ),
        ),

        // Thumbnails Row
        if (_fullImageUrls.length > 1)
          Container(
            height: 100,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              // --- (MODIFICATION) Item count is now dynamic ---
              itemCount: _fullImageUrls.length,
              itemBuilder: (context, index) {
                return _buildThumbnail(index);
              },
            ),
          ),
      ],
    );
  }

  Widget _buildThumbnail(int index) {
    bool isSelected = _selectedImageIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedImageIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.symmetric(horizontal: 4.0),
        width: 80,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey.shade300,
            width: isSelected ? 2.5 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.4),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ]
              : [],
        ),
        // --- (MODIFICATION) Use ClipRRect and CachedNetworkImage for thumbnails ---
        child: ClipRRect(
          borderRadius:
              BorderRadius.circular(9), // slightly less than container
          child: CachedNetworkImage(
            imageUrl: _fullImageUrls[index],
            fit: BoxFit.cover,
            placeholder: (context, url) => _buildShimmerPlaceholder(),
            errorWidget: (context, url, error) => const Icon(Icons.error),
          ),
        ),
      ),
    );
  }

  // --- REFINED & RESTYLED WIDGETS (Unchanged) ---

  Widget _buildTitleAndStatusSection(String title) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            title,
            style:
                GoogleFonts.poppins(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 16),
        _buildStatusBadge(widget.listing.status, widget.listing.matchesCount),
      ],
    );
  }

  Widget _buildKeyInfoSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('Key Information'),
        const SizedBox(height: 8),
        _buildInfoRow(context, Icons.location_on_outlined, 'Location',
            widget.listing.address ?? 'Not provided'),
        _buildInfoRow(context, Icons.category_outlined, 'Category',
            widget.listing.listingType.capitalizeFirstLetter()),
        _buildInfoRow(
            context,
            Icons.merge_type_outlined,
            'Type',
            widget.listing.propertyType
                .replaceAll('_', ' ')
                .capitalizeFirstLetter()),
        if (widget.listing.price != null)
          _buildInfoRow(context, Icons.currency_rupee_rounded, 'Price',
              "₹ ${widget.listing.price.toString()}"),
        if (widget.listing.vehicleBrand != null)
          _buildInfoRow(context, Icons.label_outline, 'Brand',
              widget.listing.vehicleBrand!),
        if (widget.listing.vehicleCompany != null)
          _buildInfoRow(context, Icons.directions_car_outlined, 'Model',
              widget.listing.vehicleCompany!),
        if (widget.listing.modelYear != null)
          _buildInfoRow(context, Icons.calendar_today_outlined, 'Model Year',
              widget.listing.modelYear.toString()),
        if (widget.listing.kmsDriven != null)
          _buildInfoRow(context, Icons.speed_outlined, 'KMs Driven',
              "${widget.listing.kmsDriven.toString()} km"),
      ],
    );
  }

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

  // --- HELPER WIDGETS AND FUNCTIONS (RESTYLED & Unchanged) ---

  Widget _buildInfoRow(
      BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: primaryColor, size: 22),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(
                      color: Colors.grey.shade600, fontSize: 13)),
              const SizedBox(height: 2),
              Text(value,
                  style: GoogleFonts.poppins(
                      fontSize: 16, fontWeight: FontWeight.w500)),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold));
  }

  String _getTitleForListing(Listing item) {
    switch (item.listingType?.toLowerCase()) {
      case 'vehicle':
        final brand = item.vehicleCompany ?? '';
        final model = item.vehicleBrand ?? '';
        return '$brand $model'.trim();
      case 'property':
      case 'rent':
        return '${item.propertyType.capitalizeFirstLetter()} in ${item.address?.split(',').first ?? 'Location'}';
      case 'animal':
        return "${item.propertyType.capitalizeFirstLetter()} for Sale";
      default:
        return 'Listing Details';
    }
  }

  Widget _buildStatusBadge(String status, int matchCount) {
    Color color;
    String text;
    if ((status.toLowerCase() == 'approved' ||
            status.toLowerCase() == 'pending') &&
        matchCount > 0) {
      color = primaryColor;
      text = '$matchCount ${matchCount == 1 ? "Match" : "Matches"}';
    } else {
      switch (status.toLowerCase()) {
        case 'approved':
          color = Colors.green.shade600;
          text = 'Approved';
          break;
        case 'pending':
          color = Colors.orange.shade700;
          text = 'Pending';
          break;
        case 'sold':
        case 'rented':
          color = primaryColor;
          text = status.capitalizeFirstLetter();
          break;
        case 'rejected':
        case 'closed':
          color = Colors.red.shade700;
          text = status.capitalizeFirstLetter();
          break;
        default:
          color = Colors.grey.shade600;
          text = status.capitalizeFirstLetter();
      }
    }
    return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(30)),
        child: Text(text,
            style: GoogleFonts.poppins(
                color: color, fontWeight: FontWeight.bold, fontSize: 12)));
  }
}
