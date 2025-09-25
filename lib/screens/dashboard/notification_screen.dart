// lib/screens/notification_screen.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nb_utils/nb_utils.dart';
import 'package:timeago/timeago.dart' as timeago; // Import the timeago package
import 'package:vlx_property/model/notification_model.dart';
import 'package:vlx_property/network/rest_api.dart';
import 'package:vlx_property/screens/dashboard/dashboard_screen.dart'; // Import Dashboard

import '../../utils/colors.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  late Future<List<NotificationModel>> _notificationsFuture;

  @override
  void initState() {
    super.initState();
    // Fetch notifications when the screen is first loaded
    _notificationsFuture = getNotifications();
  }

  // A method to refresh the list from the server
  void _refreshNotifications() {
    setState(() {
      _notificationsFuture = getNotifications();
    });
  }

  Future<void> _markAllAsRead() async {
    // Show a loading indicator or toast
    toast('Marking all as read...');
    await markAllNotificationsAsRead();
    toast('All notifications marked as read.', bgColor: Colors.green);
    _refreshNotifications(); // Refresh the list to show the changes
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('Notifications',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: Colors.black)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          PopupMenuButton(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'mark_all_read') {
                _markAllAsRead();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'mark_all_read',
                child: Text('Mark all as read', style: GoogleFonts.poppins()),
              ),
            ],
          ),
        ],
      ),
      body: FutureBuilder<List<NotificationModel>>(
        future: _notificationsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return _buildErrorState('Failed to load notifications.');
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }

          final notifications = snapshot.data!;
          return _buildNotificationList(notifications);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.notifications_off_outlined,
              size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text('No new notifications',
              style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 80, color: Colors.redAccent),
          const SizedBox(height: 16),
          Text(message,
              style: GoogleFonts.poppins(fontSize: 18, color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildNotificationList(List<NotificationModel> notifications) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      itemCount: notifications.length,
      separatorBuilder: (context, index) => Divider(
          height: 1, indent: 20, endIndent: 20, color: Colors.grey.shade200),
      itemBuilder: (context, index) {
        final notification = notifications[index];
        return _buildNotificationCard(notification);
      },
    );
  }

  // --- THIS IS THE CORRECTED METHOD FOR YOUR NEW REQUIREMENT ---
  Widget _buildNotificationCard(NotificationModel item) {
    // Define notification types for clear logic
    bool isMatch = item.type == 'NEW_LISTING_MATCH';
    bool isNewRequest = item.type == 'NEW_REQUEST';

    Color backgroundColor = item.isRead ? Colors.white : Colors.grey.shade100;

    return InkWell(
      onTap: () async {
        // First, mark the notification as read.
        if (!item.isRead) {
          setState(() {
            item.readAt = DateTime.now();
          });
          markNotificationAsRead(item.id);
        }

        // --- SIMPLIFIED NAVIGATION LOGIC ---
        int? targetTabIndex;

        if (isMatch) {
          // This notification should go to the "My Property" screen
          targetTabIndex = 1; // Index of 'My Property' tab is 1
        } else if (isNewRequest) {
          // This notification should go to the "Requests" screen
          targetTabIndex = 2; // Index of 'Requests' tab is 2
        }

        // Proceed with navigation only if we know which tab to open.
        if (targetTabIndex != null) {
          // Clear the entire navigation stack and push the Dashboard.
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              // We only need to pass the initialIndex to select the correct tab.
              // The Dashboard will not try to open a detail page.
              builder: (context) => DashboardScreen(
                initialIndex: targetTabIndex,
              ),
            ),
            (route) => false, // This predicate removes all previous routes
          );
        } else {
          // This 'else' block will now only be triggered for unknown notification types.
          log('Could not navigate. Unknown notification type: ${item.type}');
          toast('Could not open this notification.');
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: backgroundColor,
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 24,
              backgroundColor: primaryColor.withOpacity(0.1),
              child: Icon(
                // Use different icons based on type
                isMatch ? Icons.location_on_rounded : Icons.campaign_rounded,
                color: primaryColor,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: GoogleFonts.poppins(
                        color: Colors.grey.shade700, height: 1.4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    timeago.format(item.createdAt), // Use timeago here
                    style:
                        GoogleFonts.poppins(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
