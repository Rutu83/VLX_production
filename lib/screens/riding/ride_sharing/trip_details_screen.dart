// import 'dart:async';
// import 'package:flutter/material.dart';
// import 'package:google_fonts/google_fonts.dart';
// import 'package:url_launcher/url_launcher.dart';
// import 'package:vlx_property/network/network_utils.dart';
// import 'package:vlx_property/screens/riding/ride_sharing/ride_history_screen.dart';
// import '../../../utils/widgets/trip_card.dart';
// import '../ride_dashboard_screen.dart';
//
// class TripDetailsScreen extends StatefulWidget {
//   final TripItem trip;
//   final int? offerId;
//   final int? requestId;
//
//   const TripDetailsScreen({
//     super.key,
//     required this.trip,
//     this.offerId,
//     this.requestId,
//   });
//
//   @override
//   State<TripDetailsScreen> createState() => _TripDetailsScreenState();
// }
//
// class _TripDetailsScreenState extends State<TripDetailsScreen> {
//   bool get isLift => widget.trip.kind == Kind.lift;
//   bool get isDriver => widget.trip.role == Role.driver;
//
//   bool _loading = true;
//   String? _error;
//   Map<String, dynamic>? _data;
//
//   @override
//   void initState() {
//     super.initState();
//     _fetch();
//   }
//
//   Future<void> _fetch() async {
//     setState(() {
//       _loading = true;
//       _error = null;
//     });
//
//     try {
//       final roleStr = isDriver ? 'driver' : 'passenger';
//       final kindStr = isLift ? 'lift' : 'ride';
//       late final String endpoint;
//
//       if (isDriver) {
//         final id = widget.offerId;
//         if (id == null) throw 'Missing offer id';
//         endpoint = 'trip-details?offer_id=$id&role=$roleStr&kind=$kindStr';
//       } else {
//         final id = widget.requestId;
//         if (id == null) throw 'Missing request id';
//         endpoint = 'trip-details?request_id=$id&role=$roleStr&kind=$kindStr';
//       }
//
//       final resp = await makeAuthenticatedRequest(endpoint);
//       final json = await handleResponse(resp);
//       if (json is! Map) throw 'Unexpected response shape: ${json.runtimeType}';
//       setState(() => _data = Map<String, dynamic>.from(json));
//     } catch (e) {
//       setState(() => _error = e.toString());
//     } finally {
//       if (mounted) setState(() => _loading = false);
//     }
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     final gradient = isLift
//         ? const LinearGradient(colors: [Color(0xFF7E57C2), Color(0xFF5E35B1)])
//         : const LinearGradient(colors: [Color(0xFFFFB74D), Color(0xFFFB8C00)]);
//
//     final topTitle = (_data?['title'] ?? widget.trip.title).toString();
//     final topDate = (_data?['date_label'] ?? widget.trip.dateLabel).toString();
//     final topPrice = (_data?['price_label'] ?? widget.trip.priceLabel).toString();
//
//     return Scaffold(
//       backgroundColor: AppRideColors.surfaceContainerLowest,
//       appBar: AppBar(
//         elevation: 0,
//         title: Text(
//           '${isDriver ? "Driver" : "Passenger"} • ${isLift ? "Lift" : "Ride"}',
//           style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
//         ),
//         backgroundColor: AppRideColors.surface,
//         foregroundColor: AppRideColors.onSurface,
//         centerTitle: true,
//       ),
//       body: _loading
//           ? const _DetailsSkeleton()
//           : (_error != null
//           ? _ErrorView(message: _error!, onRetry: _fetch)
//           : RefreshIndicator(
//         onRefresh: _fetch,
//         child: ListView(
//           padding: EdgeInsets.zero,
//           children: [
//             Container(
//               decoration: BoxDecoration(gradient: gradient),
//               padding:
//               const EdgeInsets.fromLTRB(20, 40, 20, 32),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(topTitle,
//                       style: GoogleFonts.poppins(
//                         color: Colors.white,
//                         fontSize: 22,
//                         fontWeight: FontWeight.bold,
//                       )),
//                   const SizedBox(height: 8),
//                   Text(topDate,
//                       style: GoogleFonts.poppins(
//                         color: Colors.white.withOpacity(0.9),
//                       )),
//                   const SizedBox(height: 12),
//                   _chip(widget.trip.status.name.toUpperCase()),
//                 ],
//               ),
//             ),
//             Container(
//               color: AppRideColors.surface,
//               padding: const EdgeInsets.all(20),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   _infoRow(Icons.directions_car_rounded, "Type",
//                       isLift ? "Lift (Inter-city)" : "Ride (In-city)"),
//                   const SizedBox(height: 12),
//                   _infoRow(Icons.access_time_rounded, "Date & Time",
//                       topDate),
//                   const Divider(height: 32),
//
//                   if (isDriver)
//                     _buildDriverSection(_data)
//                   else
//                     _buildPassengerSection(_data),
//
//                   const SizedBox(height: 24),
//                 ],
//               ),
//             ),
//           ],
//         ),
//       )),
//     );
//   }
//
//   Widget _chip(String text) => Container(
//     padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//     decoration: BoxDecoration(
//       color: Colors.white.withOpacity(0.2),
//       borderRadius: BorderRadius.circular(12),
//     ),
//     child: Text(text,
//         style: GoogleFonts.poppins(
//             color: Colors.white, fontWeight: FontWeight.w600)),
//   );
//
//   Widget _infoRow(IconData icon, String label, String value) => Row(
//     children: [
//       Icon(icon, color: AppRideColors.primaryColor),
//       const SizedBox(width: 12),
//       Expanded(
//         child:
//         Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//           Text(label,
//               style: GoogleFonts.poppins(
//                   color: AppRideColors.onSurfaceVariant)),
//           Text(value.isNotEmpty ? value : '—',
//               style: GoogleFonts.poppins(
//                   fontWeight: FontWeight.w600,
//                   color: AppRideColors.onSurface)),
//         ]),
//       )
//     ],
//   );
//
//   // ---------------- Dynamic Sections ----------------
//   Widget _buildDriverSection(Map<String, dynamic>? data) {
//     final passengers = (data?['passengers'] is List)
//         ? (data!['passengers'] as List)
//         .map((e) => Map<String, dynamic>.from(e as Map))
//         .toList()
//         : const <Map<String, dynamic>>[];
//
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         _sectionHeader("👥 Matched Passengers", count: passengers.length),
//         if (passengers.isEmpty)
//           Text('No matched passengers yet',
//               style: GoogleFonts.poppins(color: AppRideColors.onSurfaceVariant)),
//         ...passengers.map((p) {
//           final name = (p['name'] ?? 'Passenger').toString();
//           final mobile = (p['mobile'] ?? '').toString();
//           return _buildGradientCard(
//             child: ListTile(
//               leading: CircleAvatar(
//                 radius: 24,
//                 backgroundColor: AppRideColors.primaryContainer,
//                 child: const Icon(Icons.person_rounded,
//                     color: AppRideColors.onPrimaryContainer),
//               ),
//               title:
//               Text(name, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
//               subtitle: Text(
//                 mobile.isNotEmpty ? mobile : '—',
//                 style: GoogleFonts.poppins(
//                     color: AppRideColors.onSurfaceVariant),
//               ),
//               trailing: IconButton(
//                 icon: const Icon(Icons.phone_rounded),
//                 color: mobile.isEmpty
//                     ? Colors.grey
//                     : AppRideColors.primaryColor,
//                 onPressed: mobile.isEmpty ? null : () => _dial(mobile),
//               ),
//             ),
//           );
//         }),
//       ],
//     );
//   }
//
//   Widget _buildPassengerSection(Map<String, dynamic>? data) {
//     final driver = (data?['driver'] is Map)
//         ? Map<String, dynamic>.from(data!['driver'] as Map)
//         : <String, dynamic>{};
//     final offers = (data?['offers'] is List)
//         ? (data!['offers'] as List)
//         .map((e) => Map<String, dynamic>.from(e as Map))
//         .toList()
//         : const <Map<String, dynamic>>[];
//
//     if (driver.isNotEmpty) {
//       final dName = (driver['name'] ?? 'Driver').toString();
//       final dMobile = (driver['mobile'] ?? '').toString();
//       final vehicle = (driver['vehicle'] ?? '—').toString();
//       final plate = (driver['vehicle_number'] ?? '').toString();
//       final price = (driver['price_label'] ?? '—').toString();
//
//       return Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           _sectionHeader("🚗 Driver Details"),
//           _buildGradientCard(
//             child: ListTile(
//               leading: const CircleAvatar(
//                 radius: 28,
//                 backgroundColor: Colors.deepPurpleAccent,
//                 child: Icon(Icons.drive_eta_rounded, color: Colors.white),
//               ),
//               title: Text(dName,
//                   style: GoogleFonts.poppins(
//                       fontWeight: FontWeight.w700, fontSize: 16)),
//               subtitle: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(vehicle,
//                       style: GoogleFonts.poppins(
//                           color: AppRideColors.onSurfaceVariant)),
//                   Text(plate,
//                       style: GoogleFonts.poppins(
//                           color: AppRideColors.onSurfaceVariant)),
//                   Text(dMobile,
//                       style: GoogleFonts.poppins(color: Colors.grey[700])),
//                 ],
//               ),
//               trailing: IconButton(
//                 icon: const Icon(Icons.phone_rounded),
//                 color: dMobile.isEmpty
//                     ? Colors.grey
//                     : AppRideColors.primaryColor,
//                 onPressed: dMobile.isEmpty ? null : () => _dial(dMobile),
//               ),
//             ),
//           ),
//           _buildInfoTile(
//             icon: Icons.currency_rupee_rounded,
//             title: "Fare",
//             subtitle: "Total",
//             trailing: price,
//           ),
//         ],
//       );
//     }
//
//     // Matched offers (if no driver yet)
//     return Column(
//       crossAxisAlignment: CrossAxisAlignment.start,
//       children: [
//         _sectionHeader("🎯 Matched Offers", count: offers.length),
//         if (offers.isEmpty)
//           Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: Text('No matched offers available',
//                 style: GoogleFonts.poppins(
//                     color: AppRideColors.onSurfaceVariant)),
//           ),
//         ...offers.map((m) {
//           final name = (m['driver_name'] ?? 'Driver').toString();
//           final mobile = (m['mobile'] ?? '').toString();
//           final vehicle = (m['vehicle'] ?? '—').toString();
//           final price = (m['price_label'] ?? '').toString();
//
//           return _buildGradientCard(
//             child: ListTile(
//               leading: CircleAvatar(
//                 backgroundColor: AppRideColors.primaryContainer,
//                 child: const Icon(Icons.person_outline_rounded,
//                     color: AppRideColors.onPrimaryContainer),
//               ),
//               title: Text(name,
//                   style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
//               subtitle: Text('$vehicle • $price',
//                   style: GoogleFonts.poppins(
//                       color: AppRideColors.onSurfaceVariant)),
//               trailing: IconButton(
//                 icon: const Icon(Icons.phone_rounded),
//                 color: mobile.isEmpty
//                     ? Colors.grey
//                     : AppRideColors.primaryColor,
//                 onPressed: mobile.isEmpty ? null : () => _dial(mobile),
//               ),
//             ),
//           );
//         }),
//       ],
//     );
//   }
//
//   // ---------------- Helper UI ----------------
//   Widget _buildGradientCard({required Widget child}) => Container(
//     margin: const EdgeInsets.symmetric(vertical: 8),
//     padding: const EdgeInsets.all(12),
//     decoration: BoxDecoration(
//       gradient: LinearGradient(
//         colors: [
//           AppRideColors.surface,
//           AppRideColors.surface.withOpacity(0.95),
//         ],
//       ),
//       borderRadius: BorderRadius.circular(16),
//       boxShadow: [
//         BoxShadow(
//           color: Colors.black.withOpacity(0.05),
//           blurRadius: 10,
//           offset: const Offset(0, 4),
//         ),
//       ],
//     ),
//     child: child,
//   );
//
//   Widget _buildInfoTile(
//       {required IconData icon,
//         required String title,
//         required String subtitle,
//         required String trailing}) =>
//       Row(
//         children: [
//           Container(
//             padding: const EdgeInsets.all(8),
//             decoration: BoxDecoration(
//               color: Colors.blueAccent.withOpacity(0.1),
//               borderRadius: BorderRadius.circular(10),
//             ),
//             child: Icon(icon, color: Colors.blueAccent, size: 22),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.start,
//                 children: [
//                   Text(title,
//                       style: const TextStyle(
//                           fontWeight: FontWeight.w600, fontSize: 15)),
//                   Text(subtitle,
//                       style:
//                       const TextStyle(color: Colors.grey, fontSize: 13)),
//                 ],
//               )),
//           Text(trailing,
//               style: const TextStyle(
//                   fontWeight: FontWeight.w600, color: Colors.black87)),
//         ],
//       );
//
//   Widget _sectionHeader(String title, {int? count}) => Padding(
//     padding: const EdgeInsets.only(bottom: 8.0, top: 16.0),
//     child: Row(
//       children: [
//         Text(title,
//             style: GoogleFonts.poppins(
//                 fontSize: 16, fontWeight: FontWeight.w700)),
//         if (count != null)
//           Text(" ($count)",
//               style: GoogleFonts.poppins(color: Colors.grey)),
//       ],
//     ),
//   );
//
//   Future<void> _dial(String phone) async {
//     final uri = Uri(scheme: 'tel', path: phone);
//     if (await canLaunchUrl(uri)) await launchUrl(uri);
//   }
// }
//
// // ---------------- Skeleton + Error ----------------
// class _DetailsSkeleton extends StatelessWidget {
//   const _DetailsSkeleton();
//   @override
//   Widget build(BuildContext context) => const Center(
//       child: Padding(
//           padding: EdgeInsets.all(24), child: CircularProgressIndicator()));
// }
//
// class _ErrorView extends StatelessWidget {
//   final String message;
//   final VoidCallback onRetry;
//   const _ErrorView({required this.message, required this.onRetry});
//
//   @override
//   Widget build(BuildContext context) => Center(
//     child: Padding(
//       padding: const EdgeInsets.all(24),
//       child: Column(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           Text("Error: $message",
//               textAlign: TextAlign.center,
//               style: const TextStyle(
//                   color: Colors.redAccent, fontSize: 16)),
//           const SizedBox(height: 12),
//           ElevatedButton(onPressed: onRetry, child: const Text("Retry"))
//         ],
//       ),
//     ),
//   );
// }
