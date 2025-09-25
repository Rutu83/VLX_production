// lib/screens/dashboard/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:vlx_property/screens/dashboard/pages/home_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/my_properties_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/profile_screen.dart';
import 'package:vlx_property/screens/dashboard/pages/requests_screen.dart';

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

    // --- THIS IS THE ONLY LOGIC NEEDED IN initState ---
    // Set the initial tab index from the widget's parameters, or default to 0.
    _selectedIndex = widget.initialIndex ?? 0;
    // ---------------------------------------------------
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
