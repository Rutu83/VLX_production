// lib/screens/home_screen.dart

import 'package:badges/badges.dart'
    as badges; // Import the package with a prefix
import 'package:cached_network_image/cached_network_image.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vlx_property/model/slider_item_model.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/screens/dashboard/catgory_screen.dart';
import 'package:vlx_property/screens/dashboard/notification_screen.dart';
import 'package:vlx_property/screens/domestic_animal/domestic_animal_screen.dart';
import 'package:vlx_property/screens/property/pg-hostel/pg_hostel_screen.dart';
import 'package:vlx_property/screens/property/property_type_screen.dart';
import 'package:vlx_property/screens/vehicle/vehicle_screen.dart';

import '../../../main.dart';
import '../../../utils/configs.dart';
import '../../riding/ride_dashboard_screen.dart';
import '../nearby_listings_screen.dart' hide BASE_IMAGE_URL;

int _currentSliderIndex = 0;
late Future<List<SliderItem>> _sliderFuture;
final CarouselSliderController _carouselController = CarouselSliderController();

// --- YOUR PROVIDED COLORS ---
class AppColors {
  static const Color primary = Colors.blue;
// These can be used as base colors if needed elsewhere
// static const Color secondary = Color(0xFF03DAC6);
// static const Color accent = Color(0xFFFFC107);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Helper method for navigation.
  void _navigateToCategory(BuildContext context, String categoryName) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CategoryDetailScreen(categoryTitle: categoryName),
      ),
    );
  }

  int _unreadNotificationCount = 0;
  AppUpdateInfo? _updateInfo;

  void _navigateToNearbyListings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NearbyListingsScreen()),
    );
  }

  @override
  void initState() {
    super.initState();
    _sliderFuture = getActiveSliders();
    _checkForUpdate();

    appStore.fetchUnreadCount();
  }


  Future<void> _checkForUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      debugPrint('⚠️ ${info}');

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        if (info.immediateUpdateAllowed) {
          await InAppUpdate.performImmediateUpdate();
        } else {
          _redirectToPlayStore();
        }
      }
    } catch (e) {
      if (e is PlatformException && e.code == 'TASK_FAILURE') {
        debugPrint('⚠️ Update not allowed — likely not Play Store build or restricted device.');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Update not available right now. Please try again later.',
            ),
          ),
        );
      } else {
        debugPrint('Error checking update: $e');
      }
    }
  }



  void _startImmediateUpdate() {
    InAppUpdate.performImmediateUpdate().catchError((e) {
      print("Error performing update: $e");
      _redirectToPlayStore();
    });
  }

  void _redirectToPlayStore() async {
    String playStoreUrl =
        "https://play.google.com/store/apps/details?id=com.vlx.vlx";

    if (await canLaunch(playStoreUrl)) {
      await launch(playStoreUrl);
    } else {
      print("Could not launch Play Store.");
    }
  }

  Future<void> _navigateToNotifications() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const NotificationScreen()),
    );
    // 3. RE-FETCH COUNT when returning from the notification screen
    appStore.fetchUnreadCount();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final double childAspectRatio = screenWidth < 360 ? 0.85 : 0.9;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          // The main Column is now the direct child to allow the slider to be full-width
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Header is now inside its own padding ---
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: Colors.grey.shade200, // Fallback color
                      child: ClipOval(
                        child: Image.asset(
                          "assets/logo.jpg",
                          fit: BoxFit
                              .cover, // This makes the image fill the circle
                          width: 44.0, // Diameter (2 * radius)
                          height: 44.0, // Diameter (2 * radius)
                          errorBuilder: (context, error, stackTrace) {
                            return Icon(Icons.person,
                                color: Colors.grey.shade700);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hi, ${appStore.name ?? "Guest"}!',
                            style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87)),
                        SizedBox(height: 4),
                        Text('Discover your next chapter.',
                            style: TextStyle(fontSize: 16, color: Colors.grey)),
                      ],
                    ),
                    const Spacer(),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.grey.withOpacity(0.1),
                              spreadRadius: 1,
                              blurRadius: 10)
                        ],
                      ),
                      child: badges.Badge(
                        position: badges.BadgePosition.topEnd(top: 4, end: 4),
                        badgeContent: Text(
                          appStore.unreadNotificationCount.toString(),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 10),
                        ),
                        showBadge: appStore.unreadNotificationCount > 0,
                        child: IconButton(
                          icon: const Icon(Icons.notifications_none_rounded,
                              color: AppColors.primary),
                          onPressed: _navigateToNotifications,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // --- IMAGE SLIDER IS PLACED HERE ---
              const SizedBox(height: 15),
              FutureBuilder<List<SliderItem>>(
                future: _sliderFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return Container(
                      height: 147.0 + 36.0,
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(
                          color: AppColors.primary),
                    );
                  }
                  if (snapshot.hasError) {
                    return Container(
                      height: 145.0,
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                          'Failed to load promotions. Please try again later.',
                          textAlign: TextAlign.center),
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  final sliderItems = snapshot.data!;
                  return _buildImageSlider(sliderItems);
                },
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: _buildExploreNearbyCard(),
              ),
              const SizedBox(height: 8),
              // --- The rest of the content has its own padding ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- Tagline ---
                    const Text(
                      'Select an option to get started\nyour journey with us',
                      style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                          height: 1.3),
                    ),
                    const SizedBox(height: 20),
                    // --- Responsive Category Grid with New Colors ---
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: childAspectRatio,
                      children: [
                        _buildCategoryCard(
                          icon: Icons.home_work_outlined,
                          title: 'Real Estate / Property',
                          subtitle: 'Buy, Sell, or Rent',
                          gradient: const LinearGradient(
                              colors: [Color(0xFF7A6BFF), Color(0xFF483FDD)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const PropertyTypeScreen()),
                            );
                          },
                        ),
                        _buildCategoryCard(
                          icon: Icons.directions_car_filled_outlined,
                          title: 'Vehicle',
                          subtitle: 'Buy or Sell',
                          gradient: const LinearGradient(
                              colors: [
                                Color(0xFFFFD54F), // Light Yellow
                                Color(0xFFF57C00) // Deep Orange
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const VehicleScreen()),
                            );
                          },
                        ),
                        _buildCategoryCard(
                          icon: Icons.apartment_outlined,
                          title: 'PG / Hostel',
                          subtitle: 'Find accommodations',
                          gradient: const LinearGradient(
                              colors: [Color(0xFF5A9DEF), Color(0xFF1A6DD3)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => const PgHostelScreen()),
                            );
                          },
                        ),
                        _buildCategoryCard(
                          icon: Icons.pets_outlined,
                          title: 'Dairy/Farming Related Animal',
                          subtitle: 'ખરીદ-વેચાણ, આરોગ્ય',
                          gradient: const LinearGradient(
                              colors: [
                                Color(0xFF4DB6AC), // Light Teal
                                Color(0xFF00796B) // Deep Teal/Green
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) =>
                                      const DomesticAnimalScreen()),
                            );
                          },
                        ),
                        _buildCategoryCard(
                          icon: Icons.alt_route, // A great icon for ride sharing/routes
                          title: 'Traveling',
                          subtitle: 'Find a Traveler',
                          gradient: const LinearGradient(
                              colors: [
                                Color(0xFF26A69A), // Teal
                                Color(0xFF00ACC1)  // Cyan
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight),
                          onTap: () {
                            // This will navigate to the entry screen of your new module
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const RideDashboardScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- NEW WIDGET FOR THE EXPLORE CARD ---
  Widget _buildExploreNearbyCard() {
    return GestureDetector(
      onTap: _navigateToNearbyListings,
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF43A047), Color(0xFF1DE9B6)], // Green to Teal gradient
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1DE9B6).withOpacity(0.4),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Explore Nearby',
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Find properties, vehicles & more in your area.',
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            const Icon(
              Icons.travel_explore_rounded,
              color: Colors.white,
              size: 50,
            ),
          ],
        ),
      ),
    );
  }


  // --- REBUILT RESPONSIVE CARD WIDGET ---
  Widget _buildCategoryCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final double titleSize = (screenWidth * 0.045).clamp(16.0, 20.0);
    final double subtitleSize = (screenWidth * 0.035).clamp(12.0, 14.0);
    final double iconSize = (screenWidth * 0.09).clamp(35.0, 45.0);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.last.withOpacity(0.4),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: Colors.white, size: iconSize),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: titleSize,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      color: Colors.white.withOpacity(0.85),
                      fontSize: subtitleSize,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchVideoUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      // Show an error if the URL can't be launched
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch $url')),
      );
    }
  }

  // --- WIDGET TO BUILD THE SLIDER (accepts data as a parameter) ---
  Widget _buildImageSlider(List<SliderItem> sliderItems) {
    return Column(
      children: [
        CarouselSlider.builder(
          itemCount: sliderItems.length,
          itemBuilder: (context, index, realIndex) {
            final sliderItem = sliderItems[index];
            final fullImageUrl = BASE_IMAGE_URL + sliderItem.imagePath;

            return Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: MediaQuery.of(context).size.width,
                  margin: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16.0),
                    child: CachedNetworkImage(
                      imageUrl: fullImageUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) =>
                          Container(color: Colors.grey[200]),
                      errorWidget: (context, url, error) =>
                          const Icon(Icons.error),
                    ),
                  ),
                ),
                if (sliderItem.videoUrl != null &&
                    sliderItem.videoUrl!.isNotEmpty)
                  GestureDetector(
                    onTap: () => _launchVideoUrl(sliderItem.videoUrl!),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle),
                      child: const Icon(Icons.play_arrow_rounded,
                          color: Colors.white, size: 36),
                    ),
                  ),
              ],
            );
          },
          options: CarouselOptions(
            height: 145.0,
            autoPlay:
                sliderItems.length > 1, // Only autoplay if more than one item
            viewportFraction: 1.0,
            onPageChanged: (index, reason) {
              setState(() => _currentSliderIndex = index);
            },
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: sliderItems.asMap().entries.map((entry) {
            return GestureDetector(
              onTap: () => _carouselController.animateToPage(entry.key),
              child: Container(
                width: 8.0,
                height: 8.0,
                margin:
                    const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (Theme.of(context).brightness == Brightness.dark
                          ? Colors.white
                          : AppColors.primary)
                      .withOpacity(
                          _currentSliderIndex == entry.key ? 0.9 : 0.4),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
