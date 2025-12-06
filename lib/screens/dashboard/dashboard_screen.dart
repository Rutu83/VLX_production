// lib/screens/dashboard/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vlx_property/screens/dashboard/pages/home_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/my_properties_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/profile_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/requests_screen.dart';
import 'package:in_app_update/in_app_update.dart';

class DashboardScreen extends StatefulWidget {
  // --- KEEP ONLY THE initialIndex PARAMETER ---
  final int? initialIndex;
  // ------------------------------------------

  const DashboardScreen({
    super.key,
    this.initialIndex,
    // The `navigateTo` and `navigationId` parameters are no longer needed
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  AppUpdateInfo? _updateInfo;

  // List of pages to be shown in the body (this remains the same)
  static const List<Widget> _widgetOptions = <Widget>[
    HomeScreen(),
    MyPropertiesScreen(),
    RequestsScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _checkForUpdate();
    // --- THIS IS THE ONLY LOGIC NEEDED IN initState ---
    // Set the initial tab index from the widget's parameters, or default to 0.
    _selectedIndex = widget.initialIndex ?? 0;
    // ---------------------------------------------------
  }


  Future<void> _checkForUpdate() async {
    try {
      _updateInfo = await InAppUpdate.checkForUpdate();

      if (_updateInfo?.updateAvailability ==
          UpdateAvailability.updateAvailable) {
        if (_updateInfo!.immediateUpdateAllowed) {
          // Start an immediate update
          _startImmediateUpdate();
        } else {
          // Redirect to Play Store if immediate update is not allowed
          _redirectToPlayStore();
        }
      }
    } catch (e) {
      print("Error checking update: $e");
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

  // The `_handleDeepLinkNavigation` method is no longer needed and has been removed.

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_rounded),
            label: 'My Property',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.apartment_rounded),
            label: 'Requests',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profile',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue,
        unselectedItemColor: Colors.grey.shade600,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed, // To show all labels
        backgroundColor: Colors.white,
        elevation: 10,
      ),
    );
  }
}
