// lib/screens/common_widgets/dashboard_scaffold.dart
import 'package:flutter/material.dart';

// 1. Define a simple data class for our navigation items.
// This is much better than using BottomNavigationBarItem for a custom UI.
class NavItem {
  final IconData iconData;
  final String label;

  const NavItem({required this.iconData, required this.label});
}

class DashboardScaffold extends StatefulWidget {
  final Widget header;
  final List<Widget> pages;
  // 2. Change the parameter to accept our new NavItem class.
  final List<NavItem> navItems;
  final FloatingActionButton floatingActionButton;
  final Color primaryColor;

  const DashboardScaffold({
    super.key,
    required this.header,
    required this.pages,
    required this.navItems,
    required this.floatingActionButton,
    this.primaryColor = const Color(0xFF00A99D),
  });

  @override
  State<DashboardScaffold> createState() => _DashboardScaffoldState();
}

class _DashboardScaffoldState extends State<DashboardScaffold> {
  late PageController _pageController;
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _selectedIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
      // Animate to the page for a smoother transition
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      body: SafeArea(
        child: Column(
          children: [
            widget.header,
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(), // Disable swipe
                children: widget.pages,
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: widget.floatingActionButton,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        color: Colors.white,
        shape: const CircularNotchedRectangle(),
        notchMargin: 8.0,
        elevation: 10,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: _buildNavItems(),
        ),
      ),
    );
  }

  // Helper method to build the list of navigation items
  List<Widget> _buildNavItems() {
    List<Widget> items = [];
    for (int i = 0; i < widget.navItems.length; i++) {
      // Add a placeholder for the FAB in the middle
      if (i == widget.navItems.length ~/ 2) {
        items.add(const Expanded(child: SizedBox(width: 40)));
      }

      final item = widget.navItems[i];
      items.add(
        Expanded(
          child: InkWell(
            onTap: () => _onItemTapped(i),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 3. This is the corrected part. We now use item.iconData
                  Icon(
                    item.iconData, // Use the IconData from our NavItem class
                    color: _selectedIndex == i
                        ? widget.primaryColor
                        : const Color(0xFF5A646D),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label, // Use the label from our NavItem class
                    style: TextStyle(
                      color: _selectedIndex == i
                          ? widget.primaryColor
                          : const Color(0xFF5A646D),
                      fontWeight: _selectedIndex == i
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return items;
  }
}
