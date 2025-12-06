import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vlx_property/screens/riding/ride_sharing/ride_history_screen.dart' hide AppRideColors;

import '../../screens/riding/ride_dashboard_screen.dart';
import '../../screens/riding/ride_sharing/trip_details_screen.dart';

class TripItem {
  final String title;
  final String dateLabel;
  final String seatsLabel;
  final String priceLabel;
  final TripStatus status;
  final Role role;
  final Kind kind;
  final Gradient gradient;

  TripItem({
    required this.title,
    required this.dateLabel,
    required this.seatsLabel,
    required this.priceLabel,
    required this.status,
    required this.role,
    required this.kind,
    required this.gradient,
  });
}

class TripCard extends StatelessWidget {
  final TripItem item;

  /// NEW: IDs for details screen.
  /// - For Driver cards (offers) pass [offerId].
  /// - For Passenger cards (requests) pass [requestId].
  final int? offerId;
  final int? requestId;

  const TripCard({
    super.key,
    required this.item,
    this.offerId,
    this.requestId,
  });

  @override
  Widget build(BuildContext context) {
    final isLift = item.kind == Kind.lift;
    final isDriver = item.role == Role.driver;

    return Card(
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: () {
          // Guard: ensure correct id is present based on role
          if (isDriver) {
            if (offerId == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Missing offer_id to open details')),
              );
              return;
            }
            // Navigator.push(
            //   context,
            //   // MaterialPageRoute(
            //   //   builder: (_) => TripDetailsScreen(
            //   //     trip: item,
            //   //     offerId: offerId,
            //   //   ),
            //   // ),
            // );
          } else {
            if (requestId == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Missing request_id to open details')),
              );
              return;
            }
            // Navigator.push(
            //   context,
            //   // MaterialPageRoute(
            //   //   builder: (_) => TripDetailsScreen(
            //   //     trip: item,
            //   //     requestId: requestId,
            //   //   ),
            //   // ),
            // );
          }
        },
        child: Container(
          decoration: const BoxDecoration(
            color: AppRideColors.surface,
          ),
          child: Row(
            children: [
              // accent strip (matches dashboard gradients)
              Container(
                width: 6,
                height: 100,
                decoration: BoxDecoration(gradient: item.gradient),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // title
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppRideColors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // meta row
                      Wrap(
                        spacing: 10,
                        runSpacing: -6,
                        children: [
                          _MetaChip(icon: Icons.event, label: item.dateLabel),
                          _MetaChip(
                            icon: isLift
                                ? Icons.airline_seat_recline_normal_rounded
                                : Icons.person_rounded,
                            label: item.seatsLabel,
                          ),
                          _MetaChip(icon: Icons.currency_rupee, label: item.priceLabel),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _StatusPill(status: item.status),
                          const Spacer(),
                          _RolePill(role: item.role, kind: item.kind),
                        ],
                      )
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppRideColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppRideColors.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              color: AppRideColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final TripStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final text = {
      TripStatus.upcoming: 'Upcoming',
      TripStatus.matched: 'Matched',
      TripStatus.cancelled: 'Cancelled'
    }[status]!;

    final bg = {
      TripStatus.upcoming: AppRideColors.primaryContainer,
      TripStatus.matched: const Color(0xFFD0F0D6),
      TripStatus.cancelled: const Color(0xFFFFE0E0),
    }[status]!;

    final fg = {
      TripStatus.upcoming: AppRideColors.onPrimaryContainer,
      TripStatus.matched: const Color(0xFF1B5E20),
      TripStatus.cancelled: const Color(0xFFB71C1C),
    }[status]!;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }
}

class _RolePill extends StatelessWidget {
  final Role role;
  final Kind kind;
  const _RolePill({required this.role, required this.kind});

  @override
  Widget build(BuildContext context) {
    final icon = role == Role.driver ? Icons.drive_eta_rounded : Icons.person_pin_circle;
    final text =
        '${role == Role.driver ? "Driver" : "Passenger"} • ${kind == Kind.lift ? "Lift" : "Ride"}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppRideColors.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppRideColors.onSecondaryContainer),
          const SizedBox(width: 6),
          Text(
            text,
            style: GoogleFonts.poppins(
              fontSize: 12.5,
              color: AppRideColors.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }
}
