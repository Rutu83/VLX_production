import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:collection/collection.dart'; // Import for sorting
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';

// --- 1. REAL PROJECT IMPORTS ---
import '../../model/list_property.dart';
import '../../network/rest_api.dart';
import '../../utils/configs.dart';
import '../../utils/enums.dart';

// UI & Utilities
import '../../utils/colors.dart';
import '../../utils/location_picker_screen.dart';
import '../../utils/shimmer/shimmer.dart';
import '../../utils/widgets/full_screen_image_viewer.dart';

// --- CORRECT NAVIGATION TARGET SCREENS ---
import '../domestic_animal/buy_animal_request_form_screen.dart';
import '../property/pg-hostel/pg_hostel_screen.dart';
import '../property/property_request_form_screen.dart';
import '../property/rent/rent_property_screen.dart';
import '../vehicle/add_vehicle_request_form_screen.dart';


// --- STATE HOLDER CLASS ---
class ListingTabState {
  final bool isLoading;
  final List<Listing> listings;
  final String? error;

  ListingTabState({
    this.isLoading = false,
    this.listings = const [],
    this.error,
  });
}

// --- MAIN SCREEN WIDGET ---
class NearbyListingsScreen extends StatefulWidget {
  const NearbyListingsScreen({super.key});

  @override
  State<NearbyListingsScreen> createState() => _NearbyListingsScreenState();
}

class _NearbyListingsScreenState extends State<NearbyListingsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  LocationData? _selectedLocation;

  // --- MODIFIED HERE 1: UPDATED THE UI TAB NAMES ---
  // PG/Hostel is now its own separate tab.
  final List<String> _categories = const ['Property & Rent', 'PG/Hostel', 'Vehicle', 'Animal'];

  // --- MODIFIED HERE 2: UPDATED THE API MAPPING ---
  // This map now reflects the new tab structure.
  final Map<String, List<String>> _apiCategoryMapping = {
    'Property & Rent': ['Property', 'Rent'], // This tab fetches two API categories
    'PG/Hostel': ['pg_hostel'],              // ✅ FIXED: must match listing_type in DB/API
    'Vehicle': ['Vehicle'],                 // This tab fetches one API category
    'Animal': ['Animal'],                   // This tab fetches one API category
  };

  Map<String, ListingTabState> _listingsData = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _categories.length, vsync: this);
    for (var category in _categories) {
      _listingsData[category] = ListingTabState();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_selectedLocation == null) {
        _pickLocation();
      }
    });
  }

  Future<void> _pickLocation() async {
    final result = await Navigator.push<LocationData>(
      context,
      MaterialPageRoute(
        builder: (context) => LocationPickerScreen(
          initialLocation: _selectedLocation,
        ),
      ),
    );
    if (result != null) {
      setState(() {
        _selectedLocation = result;
      });
      _fetchListingsForLocation(result);
    }
  }

  Future<void> _fetchListingsForLocation(LocationData location) async {
    for (var uiCategory in _categories) {
      _fetchListingsForCategory(uiCategory, location);
    }
  }

  // This function remains unchanged as its logic is driven by the map above.
  Future<void> _fetchListingsForCategory(String uiCategory, LocationData location) async {
    setState(() {
      _listingsData[uiCategory] = ListingTabState(isLoading: true);
    });

    try {
      final apiCategoriesToFetch = _apiCategoryMapping[uiCategory] ?? [uiCategory];
      final fetchFutures = apiCategoriesToFetch.map((apiCategory) {
        return getNearbyListings(
          latitude: location.latitude,
          longitude: location.longitude,
          category: apiCategory,
          radiusInKm: 20,
        );
      }).toList();

      final results = await Future.wait(fetchFutures);
      final List<Listing> combinedListings = results.expand((list) => list).toList();

      combinedListings.sort((a, b) {
        final distA = Geolocator.distanceBetween(
            location.latitude, location.longitude, a.latitude ?? 0.0, a.longitude ?? 0.0);
        final distB = Geolocator.distanceBetween(
            location.latitude, location.longitude, b.latitude ?? 0.0, b.longitude ?? 0.0);
        return distA.compareTo(distB);
      });

      setState(() {
        _listingsData[uiCategory] = ListingTabState(listings: combinedListings);
      });
    } catch (e) {
      setState(() {
        _listingsData[uiCategory] = ListingTabState(error: e.toString());
      });
    }
  }


  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: _buildAppBar(),
      body: _buildBody(),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: Colors.black87),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: _selectedLocation == null
          ? Text('Select Location', style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.black87))
          : GestureDetector(
        onTap: _pickLocation,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          color: Colors.transparent,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on, color: primaryColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Location', style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey.shade600)),
                    Text(
                      _selectedLocation!.address ?? 'Selected Location',
                      style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black87),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, color: Colors.grey, size: 24),
            ],
          ),
        ),
      ),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 1,
      shadowColor: Colors.grey.shade200,
      centerTitle: true,
      bottom: _selectedLocation == null
          ? null
          : TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: primaryColor,
        labelColor: primaryColor,
        unselectedLabelColor: Colors.grey.shade600,
        labelStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.poppins(),
        tabs: _categories.map((category) => Tab(text: category)).toList(),
      ),
    );
  }

  Widget _buildBody() {
    if (_selectedLocation == null) {
      return _buildLocationPrompt();
    }
    return TabBarView(
      controller: _tabController,
      children: _categories.map((category) => _buildListingTab(category)).toList(),
    );
  }

  Widget _buildLocationPrompt() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.location_on_outlined, size: 80, color: Colors.grey),
            const SizedBox(height: 24),
            Text('Select a Location', style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text('Please choose a location to see nearby listings.', style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey.shade600), textAlign: TextAlign.center),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: _pickLocation,
              icon: const Icon(Icons.map_outlined),
              label: const Text('Choose Location'),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                textStyle: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListingTab(String category) {
    final state = _listingsData[category]!;

    if (state.isLoading) {
      return Center(child: CircularProgressIndicator(color: primaryColor));
    }

    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 16),
              Text('Something went wrong', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text("Couldn't load listings. Please check your connection and try again.", style: GoogleFonts.poppins(color: Colors.grey), textAlign: TextAlign.center,),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _fetchListingsForCategory(category, _selectedLocation!),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state.listings.isEmpty) {
      return Center(
        child: Text("No listings found near you.", style: GoogleFonts.poppins(fontSize: 16, color: Colors.grey)),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 12.0),
      itemCount: state.listings.length,
      itemBuilder: (context, index) {
        return _NearbyListingCard(
          itemData: state.listings[index],
          selectedLocation: _selectedLocation,
        );
      },
    );
  }
}


// --- REUSABLE CARD WIDGET ---
class _NearbyListingCard extends StatelessWidget {
  final Listing itemData;
  final LocationData? selectedLocation;

  const _NearbyListingCard({
    required this.itemData,
    this.selectedLocation,
  });

  // Helper functions remain unchanged
  PropertyType? _getPropertyTypeFromString(String? typeString) {
    switch (typeString?.toLowerCase()) {
      case 'residential': return PropertyType.residential;
      case 'commercial': return PropertyType.commercial;
      default: return null;
    }
  }

  VehicleType? _getVehicleTypeFromString(String? typeString) {
    switch (typeString?.toLowerCase()) {
      case 'four_wheeler': return VehicleType.fourWheeler;
      case 'other_vehicle': return VehicleType.other;
      case 'two_three_wheeler': return VehicleType.twoAndThreeWheeler;
      default: return null;
    }
  }

  AnimalType? _getAnimalTypeFromString(String? typeString) {
    switch (typeString?.toLowerCase()) {
      case 'cow': return AnimalType.cow;
      case 'buffalo': return AnimalType.buffalo;
      case 'other_animal': return AnimalType.otherAnimal;
      default: return null;
    }
  }

  AccommodationType? _getAccommodationTypeFromString(String? typeString) {
    switch (typeString?.toLowerCase()) {
      case 'pg': return AccommodationType.pg;
      case 'hostel': return AccommodationType.hostel;
      default: return null;
    }
  }

  void _handleRequestButtonTap(BuildContext context) {
    Widget? targetScreen;
    final listingType = itemData.listingType.toLowerCase();
    print('get all types $listingType');

    if (listingType == 'property' || listingType == 'rent') {
      if (listingType == 'rent') {
        targetScreen = const RentPropertyScreen();
      } else {
        final propertyTypeEnum = _getPropertyTypeFromString(itemData.propertyType);
        targetScreen = PropertyRequestFormScreen(initialType: propertyTypeEnum ?? PropertyType.residential);
      }
    }
    else if (listingType == 'vehicle') {
      final vehicleTypeEnum = _getVehicleTypeFromString(itemData.propertyType);
      targetScreen = AddVehicleRequestFormScreen(initialType: vehicleTypeEnum ?? VehicleType.twoAndThreeWheeler);
    }
    // --- MODIFICATION HERE ---
    // Change the condition to check for EITHER 'pg' OR 'hostel'.
    else if (listingType == 'pg_hostel') {
      // 1. Use the new helper to convert the string to an enum
      if (listingType == 'pg' || listingType == 'hostel') {
        final accommodationTypeEnum = _getAccommodationTypeFromString(itemData.listingType);

        // 2. Pass the enum to the PgHostelScreen
        // (This assumes PgHostelScreen has a constructor like `PgHostelScreen({this.initialType})`)
        targetScreen = PgHostelScreen(initialType: accommodationTypeEnum);
      }
    }
    // --- END MODIFICATION ---
    else if (listingType == 'animal') {
      final animalTypeEnum = _getAnimalTypeFromString(itemData.propertyType);
      targetScreen = BuyAnimalRequestFormScreen(initialType: animalTypeEnum);
    }
    else {
      debugPrint("Unknown listing type from API: $listingType");
      toast("This category is not yet supported.");
      return;
    }

    if (targetScreen != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => targetScreen!),
      );
    }
  }

  String _calculateAndFormatDistance() {
    if (selectedLocation == null) return "-- km away";
    final itemLat = itemData.latitude ?? 0.0;
    final itemLng = itemData.longitude ?? 0.0;
    if (itemLat == 0.0 && itemLng == 0.0) return "Location N/A";

    final distanceInMeters = Geolocator.distanceBetween(
      selectedLocation!.latitude,
      selectedLocation!.longitude,
      itemLat,
      itemLng,
    );
    final distanceInKm = distanceInMeters / 1000;
    return '${distanceInKm.toStringAsFixed(1)} km away';
  }

  @override
  Widget build(BuildContext context) {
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
              icon: _getIconForCategory(itemData.listingType),
              iconBgColor: primaryColor.withOpacity(0.1),
              iconColor: primaryColor,
              title: '${itemData.listingType.capitalizeFirstLetter()} ${itemData.propertySubType?.capitalizeFirstLetter() ?? itemData.propertyType}',
              subtitle: itemData.description.validate(),
            ),
          ),
          _CardImageGallery(
            listing: itemData,
          ),
          _buildSection(
            context: context,
            title: 'Item Specifics',
            content: _buildItemSpecifics(context),
          ),
          const Divider(height: 1, indent: 16, endIndent: 16),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _handleRequestButtonTap(context),
                icon: const Icon(Icons.send_outlined, size: 18),
                label: Text('Send Inquiry', style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildItemSpecifics(BuildContext context) {
    List<Widget> details = [];

    details.add(_buildDetailRow(context, Icons.location_on_outlined, 'Distance', _calculateAndFormatDistance()));
    if (itemData.price != null) {
      details.add(_buildDetailRow(context, Icons.currency_rupee_outlined, 'Price', itemData.price!.toStringAsFixed(0)));
    }
    if (itemData.areaSqft.validate() > 0) {
      details.add(_buildDetailRow(context, _getIconForDetail('Area'), 'Area', '${itemData.areaSqft} sqft'));
    }
    if (itemData.condition.validate().isNotEmpty) {
      details.add(_buildDetailRow(context, _getIconForDetail('Condition'), 'Condition', itemData.condition!));
    }
    if (itemData.vehicleBrand.validate().isNotEmpty) {
      details.add(_buildDetailRow(context, _getIconForDetail('Brand'), 'Brand', itemData.vehicleBrand!));
    }
    if (itemData.modelYear != null) {
      details.add(_buildDetailRow(context, _getIconForDetail('Year'), 'Model Year', itemData.modelYear.toString()));
    }
    if (itemData.kmsDriven != null) {
      details.add(_buildDetailRow(context, _getIconForDetail('KM'), 'KM Driven', itemData.kmsDriven.toString()));
    }
    if (itemData.kmsDriven != null) {
      details.add(_buildDetailRow(context, _getIconForDetail('ownerNumber'), 'Owner', itemData.ownerNumber.toString()));
    }
    if (itemData.fuelType.validate().isNotEmpty) {
      details.add(_buildDetailRow(context, _getIconForDetail('Fuel'), 'Fuel Type', itemData.fuelType!));
    }
    if (itemData.animalAge != null) {
      details.add(_buildDetailRow(context, _getIconForDetail('Age'), 'Age (years)', itemData.animalAge.toString()));
    }
    if (itemData.color.validate().isNotEmpty) {
      details.add(_buildDetailRow(context, _getIconForDetail('Color'), 'Color', itemData.color!));
    }

    return details;
  }

  Widget _buildSection({required BuildContext context, required String title, required List<Widget> content}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.onSurface)),
          const SizedBox(height: 12),
          ...content,
        ],
      ),
    );
  }

  Widget _buildCardHeader({required BuildContext context, required IconData icon, required Color iconBgColor, required Color iconColor, required String title, required String subtitle}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: iconBgColor, shape: BoxShape.circle),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600), maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(subtitle, style: GoogleFonts.poppins(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant), maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
        padding: const EdgeInsets.only(bottom: 12.0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: primaryColor, size: 20),
          const SizedBox(width: 16),
          Expanded(flex: 2, child: Text(label, style: GoogleFonts.poppins(color: Theme.of(context).colorScheme.onSurfaceVariant))),
          const SizedBox(width: 8),
          Expanded(flex: 3, child: Text(value, style: GoogleFonts.poppins(fontWeight: FontWeight.w600), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis, maxLines: 2)),
        ]));
  }

  // This logic is already correct for the new tab structure and doesn't need to be changed.
  IconData _getIconForCategory(String? category) {
    switch (category?.toLowerCase()) {
      case 'property':
      case 'rent':
        return Icons.home_work_outlined;
      case 'vehicle':
        return Icons.directions_car_outlined;
    // --- MODIFICATION HERE ---
    // Add the new specific types here.
      case 'pg_hostel': // Keep this for backward compatibility if needed
        return Icons.night_shelter_outlined;
    // --- END MODIFICATION ---
      case 'animal':
        return Icons.pets_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  IconData _getIconForDetail(String label) {
    final lLabel = label.toLowerCase();
    if (lLabel.contains('type')) return Icons.category_outlined;
    if (lLabel.contains('brand') || lLabel.contains('model')) return Icons.label_important_outline;
    if (lLabel.contains('year')) return Icons.calendar_today_outlined;
    if (lLabel.contains('km')) return Icons.speed_outlined;
    if (lLabel.contains('fuel')) return Icons.local_gas_station_outlined;
    if (lLabel.contains('age')) return Icons.cake_outlined;
    if (lLabel.contains('color')) return Icons.color_lens_outlined;
    if (lLabel.contains('area')) return Icons.square_foot_outlined;
    if (lLabel.contains('condition')) return Icons.construction_outlined;
    if (lLabel.contains('ownerNumber')) return Icons.pin_outlined;

    return Icons.info_outline;
  }
}

// --- Image Gallery Widget (Unchanged) ---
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
