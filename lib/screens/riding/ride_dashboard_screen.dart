import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// DRIVER / PASSENGER SCREENS
import 'package:vlx_property/screens/riding/ride_sharing/driver/create_lift_screen.dart';
import 'package:vlx_property/screens/riding/ride_sharing/driver/driver_registration_screen.dart';
import 'package:vlx_property/screens/riding/ride_sharing/driver/driver_ride_mode_screen.dart';
import 'package:vlx_property/screens/riding/ride_sharing/pasanger/find_lift_screen.dart';
import 'package:vlx_property/screens/riding/ride_sharing/pasanger/find_ride_screen.dart';
import 'package:vlx_property/screens/riding/ride_sharing/ride_history_screen.dart';

// API HELPERS (unified dashboard state)
import 'package:vlx_property/network/api_ride_lift.dart';

/// --- VIBRANT, GOOGLE-INSPIRED COLORS ---
class AppRideColors {
  // Core brand
  static const primaryColor = Color(0xFF00897B); // teal
  static const primaryContainer = Color(0xFFB2DFDB);
  static const onPrimaryContainer = Color(0xFF004D40);

  static const secondaryColor = Color(0xFFFFA000); // amber
  static const secondaryContainer = Color(0xFFFFECB3);
  static const onSecondaryContainer = Color(0xFF795548);

  static const surface = Colors.white;
  static const onSurface = Color(0xFF212121);
  static const onSurfaceVariant = Color(0xFF757575);
  static const surfaceContainerLowest = Color(0xFFF5F5F5);

  // Status / feedback
  static const success = Color(0xFF2E7D32);
  static const successContainer = Color(0xFFD0F0D6);
  static const warning = Color(0xFFF57C00);
  static const warningContainer = Color(0xFFFFE9C6);
  static const error = Color(0xFFD32F2F);
  static const errorContainer = Color(0xFFFFE0E0);
  static const info = Color(0xFF1976D2);
  static const infoContainer = Color(0xFFD6EAF8);

  // Dividers / outlines / shadows
  static const outline = Color(0xFFE0E0E0);
  static const divider = Color(0xFFE6E6E6);
  static const softShadow = Color(0x1A000000); // 10% black

  // Skeleton shimmer
  static const skeletonBase = Color(0xFFE0E0E0);
  static const skeletonHighlight = Color(0xFFF0F0F0);

  // Ratings / accents
  static const star = Color(0xFFFFC107);

  // Feature palettes
  static const liftPrimary = Color(0xFF7E57C2);
  static const liftSecondary = Color(0xFF5E35B1);
  static const onLift = Colors.white;

  static const ridePrimary = Color(0xFFFFB74D);
  static const rideSecondary = Color(0xFFFB8C00);
  static const onRide = Colors.white;

  static const passengerLiftPrimary = Color(0xFF009688);
  static const passengerLiftSecondary = Color(0xFF4DB6AC);

  static const driverModePrimary = Color(0xFF43A047);
  static const driverModeSecondary = Color(0xFF26A69A);

  static const registerPrimary = Color(0xFF1E88E5);
  static const registerSecondary = Color(0xFF43A047);

  static const historyPrimary = Color(0xFF1976D2);
  static const historySecondary = Color(0xFF26C6DA);

  // Map / markers
  static const driverMarker = Color(0xFF2196F3);
  static const selectedMarker = Color(0xFF1DE9B6);

  // Gradients
  static const liftGradient = LinearGradient(
    colors: [liftPrimary, liftSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const rideGradient = LinearGradient(
    colors: [ridePrimary, rideSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const passengerLiftGradient = LinearGradient(
    colors: [passengerLiftPrimary, passengerLiftSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const driverModeGradient = LinearGradient(
    colors: [driverModePrimary, driverModeSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const registerGradient = LinearGradient(
    colors: [registerPrimary, registerSecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const historyGradient = LinearGradient(
    colors: [historyPrimary, historySecondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class RideDashboardScreen extends StatefulWidget {
  const RideDashboardScreen({super.key});
  @override
  State<RideDashboardScreen> createState() => _RideDashboardScreenState();
}

class _RideDashboardScreenState extends State<RideDashboardScreen> {
  bool _isRegistered = false; // driver profile exists?
  bool _isVerified = false;   // optional: driver verified?
  bool _isOnline = false;     // presence
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDriverState();
  }

  Future<void> _loadDriverState() async {
    setState(() => _isLoading = true);
    try {
      final state = await driverDashboardState(); // returns DriverDashboardStateModel
      if (!mounted) return;

      setState(() {
        _isRegistered = state.isRegistered;
        _isVerified   = state.isVerified && state.isRegistered;
        _isOnline     = state.isOnline && state.isRegistered;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isRegistered = false; // 🔁 fall back to registration card
        _isVerified   = false;
        _isOnline     = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load driver state: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppRideColors.surfaceContainerLowest,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppRideColors.surface,
        foregroundColor: AppRideColors.onSurface,
        centerTitle: true,
        title: Text('Travel Options', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadDriverState,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          _FadeInSlideUp(
            delay: const Duration(milliseconds: 200),
            child: Text(
              'Your Journey Starts Here',
              style: GoogleFonts.poppins(
                  fontSize: 26, fontWeight: FontWeight.w700, color: AppRideColors.onSurface),
            ),
          ),
          const SizedBox(height: 4),
          _FadeInSlideUp(
            delay: const Duration(milliseconds: 300),
            child: Text(
              'Choose your role for today.',
              style: GoogleFonts.poppins(fontSize: 16, color: AppRideColors.onSurfaceVariant),
            ),
          ),
          const SizedBox(height: 28),
          _buildDriverZone(),
          const SizedBox(height: 28),
          _buildPassengerZone(),
        ],
      ),
    );
  }

  // ---------------- DRIVER ZONE -----------------
  Widget _buildDriverZone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FadeInSlideUp(
          delay: const Duration(milliseconds: 400),
          child: Text(
            "FOR DRIVERS",
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: AppRideColors.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _FadeInSlideUp(
          delay: const Duration(milliseconds: 500),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Create Lift
              Expanded(
                child: _buildCompactActionCard(
                  icon: Icons.add_road_rounded,
                  title: 'Create a Lift',
                  subtitle: 'Plan an inter-city trip',
                  gradient: const LinearGradient(colors: [Color(0xFF7E57C2), Color(0xFF5E35B1)]),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CreateLiftScreen()),
                    );
                  },
                ),
              ),
              const SizedBox(width: 16),
              // Dynamic: Registration or Ride Mode
              Expanded(
                child: _isLoading
                    ? SizedBox(
                  height: 160,
                  child: Center(
                    child: CircularProgressIndicator(color: AppRideColors.primaryColor),
                  ),
                )
                    : (_isRegistered
                    ? _buildCompactRideModeNavCard()
                    : _buildCompactRideRegistrationCard()),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ---------------- PASSENGER ZONE -----------------
  Widget _buildPassengerZone() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FadeInSlideUp(
          delay: const Duration(milliseconds: 600),
          child: Text(
            "FOR PASSENGERS",
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.bold,
              color: AppRideColors.onSurfaceVariant,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _FadeInSlideUp(
          delay: const Duration(milliseconds: 700),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildCompactActionCard(
                      icon: Icons.directions_car_rounded,
                      title: 'Find a Lift',
                      subtitle: 'Inter-city travel',
                      gradient: const LinearGradient(colors: [Color(0xFF009688), Color(0xFF4DB6AC)]),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const FindLiftScreen()),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildCompactActionCard(
                      icon: Icons.local_taxi_rounded,
                      title: 'Find a Ride',
                      subtitle: 'In-city transport',
                      gradient: const LinearGradient(colors: [Color(0xFFFFB74D), Color(0xFFFB8C00)]),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const FindRideScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildCompactActionCard(
                      icon: Icons.history_rounded,
                      title: 'My Lift Matches',
                      subtitle: 'View all past lifts',
                      gradient: const LinearGradient(colors: [Color(0xFF1976D2), Color(0xFF26C6DA)]),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RideHistoryScreen()),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // --------- DRIVER MODE / REGISTRATION ----------
  Widget _buildCompactRideRegistrationCard() {
    return _buildCompactActionCard(
      icon: Icons.app_registration_rounded,
      title: 'Drive for Ride',
      subtitle: 'Register for on-demand trips',
      gradient: const LinearGradient(colors: [Color(0xFF1E88E5), Color(0xFF43A047)]),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DriverRegistrationScreen()),
        ).then((_) => _loadDriverState()); // refresh on return
      },
    );
  }

  Widget _buildCompactRideModeNavCard() {
    final subtitle = _isOnline ? 'You are online' : 'Go online & manage rides';
    return _buildCompactActionCard(
      icon: Icons.online_prediction_rounded,
      title: 'Ride Driver Mode',
      subtitle: subtitle,
      gradient: const LinearGradient(colors: [Color(0xFF43A047), Color(0xFF26A69A)]),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DriverRideModeScreen()),
        ).then((_) => _loadDriverState()); // refresh on return
      },
    );
  }

  // ---------------- COMPACT ACTION CARD -----------------
  Widget _buildCompactActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Gradient gradient,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 6,
      shadowColor: gradient.colors.first.withOpacity(0.4),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 160),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          decoration: BoxDecoration(gradient: gradient),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 24, color: Colors.white),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                          fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(subtitle,
                      style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.9))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- SIMPLE ANIMATION -----------------
class _FadeInSlideUp extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  const _FadeInSlideUp({
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 400),
  });
  @override
  State<_FadeInSlideUp> createState() => _FadeInSlideUpState();
}

class _FadeInSlideUpState extends State<_FadeInSlideUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacityAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacityAnimation =
        Tween<double>(begin: 0.0, end: 1.0).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOut),
        );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOut),
        );
    Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacityAnimation,
      child: SlideTransition(position: _slideAnimation, child: widget.child),
    );
  }
}
