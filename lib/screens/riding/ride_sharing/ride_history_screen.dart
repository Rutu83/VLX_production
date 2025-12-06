import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

// ✅ add your app’s network helpers (already used across your project)
import 'package:vlx_property/network/network_utils.dart'; // for makeAuthenticatedRequest + handleResponse

// --- ENUMS AND MODELS ---

enum Role { driver, passenger }
enum Kind { lift, ride }
enum TripStatus { open, upcoming, matched, cancelled }

// --- MODEL UPDATED ---
class MatchParticipant {
  final String name;
  final String phone;
  final String? vehicleName;
  final String? vehiclePlate;
  final String? address;
  final String? pickupPoint;
  final String? dropoffPoint;
  final String? price; // New field for driver-specific price

  MatchParticipant({
    required this.name,
    required this.phone,
    this.vehicleName,
    this.vehiclePlate,
    this.address,
    this.pickupPoint,
    this.dropoffPoint,
    this.price, // New field
  });

  factory MatchParticipant.fromJson(Map<String, dynamic> json) {
    return MatchParticipant(
      name: (json['name'] ?? 'Unknown User').toString(),
      phone: (json['phone'] ?? 'N/A').toString(),
      vehicleName: json['vehicle_name'] as String?,
      vehiclePlate: json['vehicle_plate'] as String?,
      address: json['address'] as String?,
      pickupPoint: json['pickup_point'] as String?,
      dropoffPoint: json['dropoff_point'] as String?,
      price: json['price'] as String?, // New field
    );
  }
}

class HistoryTrip {
  final String startPoint;
  final String endPoint;
  final String dateLabel;
  final String priceLabel; // This can now represent the passenger's budget/estimate
  final TripStatus status;
  final Role role;
  final Kind kind;
  final Gradient gradient;
  final List<MatchParticipant> matches;
  final Map<String, dynamic> extra;

  HistoryTrip({
    required this.startPoint,
    required this.endPoint,
    required this.dateLabel,
    required this.priceLabel,
    required this.status,
    required this.role,
    required this.kind,
    required this.gradient,
    this.matches = const [],
    this.extra = const {},
  });
}

class RideHistoryScreen extends StatefulWidget {
  const RideHistoryScreen({super.key});

  @override
  State<RideHistoryScreen> createState() => _RideHistoryScreenState();
}

class _RideHistoryScreenState extends State<RideHistoryScreen>
    with SingleTickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      // --- length stays 2 ---
      length: 2,
      child: Scaffold(
        backgroundColor: AppRideColors.surfaceContainerLowest,
        appBar: AppBar(
          elevation: 1,
          backgroundColor: AppRideColors.surface,
          centerTitle: true,
          title: Text(
            'Your Trips',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w700,
              color: AppRideColors.onSurface,
              fontSize: 18,
            ),
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: Container(
              color: AppRideColors.surfaceContainerLowest,
              child: TabBar(
                isScrollable: true,
                labelStyle: GoogleFonts.poppins(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
                unselectedLabelColor: AppRideColors.onSurfaceVariant,
                labelColor: AppRideColors.primaryColor,
                indicatorColor: AppRideColors.primaryColor,
                indicatorWeight: 3,
                tabs: const [
                  Tab(text: 'Driver • Matches'),
                  Tab(text: 'Passenger • Matches'),
                ],
              ),
            ),
          ),
        ),
        body: const TabBarView(
          children: [
            _HistoryTab(
              role: Role.driver,
              kind: Kind.lift,
              initialStatus: TripStatus.matched,
              showStatusChips: false,
            ),
            _HistoryTab(
              role: Role.passenger,
              kind: Kind.lift,
              initialStatus: TripStatus.matched,
              showStatusChips: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTab extends StatefulWidget {
  final Role role;
  final Kind kind;
  final TripStatus initialStatus;
  final bool showStatusChips;

  const _HistoryTab({
    required this.role,
    required this.kind,
    required this.initialStatus,
    required this.showStatusChips,
  });

  @override
  State<_HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<_HistoryTab> {
  late TripStatus _status;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = [];

  int _page = 1;
  bool _hasMore = false;
  bool _paging = false;

  bool get _isDriverOffersTab =>
      widget.role == Role.driver &&
          widget.kind == Kind.lift &&
          widget.initialStatus == TripStatus.open;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    _fetch(reset: true);
  }

  // -------------- PRODUCTION DATA --------------
  // this replaces the old static/mock data but keeps the same return shape.
  Future<Map<String, dynamic>> _getMockData(TripStatus status, Role role) async {
    final roleStr = role == Role.driver ? 'driver' : 'passenger';
    final statusStr = {
      TripStatus.open: 'open',
      TripStatus.upcoming: 'upcoming',
      TripStatus.matched: 'matched',
      TripStatus.cancelled: 'cancelled',
    }[status]!;

    return await _tripHistoryForUI(
      role: roleStr,
      status: statusStr,
      page: _page,
    );
  }

  // Hit GET /trip-history and—only for matched tabs—hydrate from /trip-history/show
  Future<Map<String, dynamic>> _tripHistoryForUI({
    required String role,   // 'driver' | 'passenger'
    required String status, // 'open' | 'upcoming' | 'history' | 'cancelled' | 'matched'
    int page = 1,
  }) async {
    // 1) LIST CALL
    final qs =
        'trip-history?role=$role&kind=lift&status=$status&page=$page'; // relative path for makeAuthenticatedRequest
    final listResp = await makeAuthenticatedRequest(qs);
    final raw = await handleResponse(listResp);

    final List dataList = (raw['data'] as List?) ?? const [];
    List<Map<String, dynamic>> rows = dataList.map<Map<String, dynamic>>((row) {
      final m = (row as Map).map((k, v) => MapEntry(k.toString(), v));
      final title = (m['title'] ?? '').toString();
      final parts = title.split('→');
      final startPoint = parts.isNotEmpty ? parts.first.trim() : '—';
      final endPoint = parts.length > 1 ? parts.last.trim() : '—';

      return {
        if (m.containsKey('offer_id')) 'offer_id': m['offer_id'],
        if (m.containsKey('request_id')) 'request_id': m['request_id'],
        'start_point': startPoint,
        'end_point': endPoint,
        'date_label': (m['date_label'] ?? '—').toString(),
        'price_label': (m['price_label'] ?? '').toString(),
        'status': (m['status'] ?? '').toString(),
        'matches': <Map<String, dynamic>>[],
      };
    }).toList();

    // 2) DETAILS (only when status == matched)
    final bool isMatched = status.toLowerCase() == 'matched';
    if (isMatched && rows.isNotEmpty) {
      final futures = rows.map((r) async {
        if (role == 'driver') {
          final offerId = r['offer_id'];
          if (offerId is int) {
            final showPath =
                'trip-history/show?role=driver&kind=lift&offer_id=$offerId';
            final detResp = await makeAuthenticatedRequest(showPath);
            final det = await handleResponse(detResp) as Map<String, dynamic>;

            // DRIVER: map passengers including pickup/dropoff
            final passengers = (det['passengers'] as List?) ?? const [];
            List<Map<String, dynamic>> mapped = passengers.map<Map<String, dynamic>>((p0) {
              final p = p0 as Map<String, dynamic>;

              String? _nz(String? s) {
                final v = (s ?? '').trim();
                return v.isEmpty ? null : v;
              }

              return {
                'name': (p['name'] ?? 'Passenger').toString(),
                'phone': (p['mobile'] ?? '').toString(),
                'pickup_point': _nz(p['pickup_point']?.toString()),
                'dropoff_point': _nz(p['dropoff_point']?.toString()),
                'vehicle_name': null,
                'vehicle_plate': null,
                'address': null,
                'price': null,
              };
            }).toList();

            r['matches'] = mapped;

            // Promote first passenger's pickup/dropoff to the header if both present
            if (mapped.isNotEmpty) {
              final first = mapped.first;
              final pp = (first['pickup_point'] ?? '').toString().trim();
              final dp = (first['dropoff_point'] ?? '').toString().trim();
              if (pp.isNotEmpty && dp.isNotEmpty) {
                r['start_point'] = pp;
                r['end_point'] = dp;
              }
            }

            r['date_label'] =
                (det['subtitle'] ?? r['date_label'] ?? '—').toString();
            r['price_label'] =
                (det['price_label'] ?? r['price_label'] ?? '').toString();
          }
        } else {
          final requestId = r['request_id'];
          if (requestId is int) {
            final showPath =
                'trip-history/show?role=passenger&kind=lift&request_id=$requestId';
            final detResp = await makeAuthenticatedRequest(showPath);
            final det = await handleResponse(detResp) as Map<String, dynamic>;

            final offers = (det['offers'] as List?) ?? const [];
            r['matches'] = offers.map<Map<String, dynamic>>((o0) {
              final o = o0 as Map<String, dynamic>;
              // "Make Model • PLATE"
              final vehicle = (o['vehicle'] ?? '').toString();
              String? vehicleName;
              String? vehiclePlate;
              if (vehicle.isNotEmpty) {
                final vp = vehicle.split('•');
                vehicleName = vp.isNotEmpty ? vp.first.trim() : null;
                vehiclePlate = vp.length > 1 ? vp.last.trim() : null;
              }
              return {
                'name': (o['driver_name'] ?? 'Driver').toString(),
                'phone': (o['mobile'] ?? '').toString(),
                'vehicle_name': vehicleName,
                'vehicle_plate': vehiclePlate,
                'address': o['address']?.toString(),
                'pickup_point': null,
                'dropoff_point': null,
                'price': (o['price_label'] ?? '').toString(),
              };
            }).toList();

            r['date_label'] =
                (det['subtitle'] ?? r['date_label'] ?? '—').toString();
          }
        }
        return r;
      }).toList();

      rows = await Future.wait(futures);
    }

    return {
      'data': rows,
      'current_page': raw['current_page'] ?? 1,
      'last_page': raw['last_page'] ?? 1,
    };
  }

  Future<void> _fetch({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _rows = [];
        _page = 1;
        _hasMore = false;
      });
    } else {
      if (_paging || !_hasMore) return;
      setState(() => _paging = true);
    }
    try {
      final json = await _getMockData(_status, widget.role); // now dynamic API
      List dataList;
      bool hasMore = false;
      int nextPage = _page;
      if (json is Map && json['data'] is List) {
        dataList = (json['data'] as List);
        final current = (json['current_page'] ?? _page) as int;
        final last = (json['last_page'] ?? current) as int;
        hasMore = current < last;
        nextPage = current + 1;
      } else {
        dataList = const [];
      }
      setState(() {
        if (reset) {
          _rows = dataList
              .cast<Map>()
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        } else {
          _rows.addAll(dataList
              .cast<Map>()
              .map((e) => Map<String, dynamic>.from(e as Map)));
        }
        _hasMore = hasMore;
        _page = nextPage;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _paging = false;
      });
    }
  }

  String _endpointFor(Role role, Kind kind, TripStatus status, int page) {
    final roleStr = role == Role.driver ? 'driver' : 'passenger';
    final kindStr = kind == Kind.lift ? 'lift' : 'ride';
    String statusStr = {
      TripStatus.open: 'open',
      TripStatus.upcoming: 'upcoming',
      TripStatus.matched: 'matched',
      TripStatus.cancelled: 'cancelled',
    }[status]!;
    if (role == Role.driver &&
        kind == Kind.lift &&
        status != TripStatus.matched &&
        status != TripStatus.cancelled) {
      statusStr = 'open';
    }
    return 'trip-history?role=$roleStr&kind=$kindStr&status=$statusStr&page=$page';
  }

  TripStatus _statusFromServer(String? s) {
    final v = (s ?? '').toLowerCase();
    switch (v) {
      case 'open':
      case 'upcoming':
      case 'accepted':
      case 'arriving':
      case 'in_progress':
      case 'confirmed':
        return TripStatus.upcoming;
      case 'matched':
        return TripStatus.matched;
      case 'cancelled':
        return TripStatus.cancelled;
      default:
        return _status;
    }
  }

  HistoryTrip _mapServerRowToHistoryTrip(Map<String, dynamic> m) {
    final isLift = widget.kind == Kind.lift;
    final gradient = isLift
        ? const LinearGradient(colors: [Color(0xFF7E57C2), Color(0xFF5E35B1)])
        : const LinearGradient(colors: [Color(0xFFFFB74D), Color(0xFFFB8C00)]);
    final List<MatchParticipant> matches = (m['matches'] as List? ?? [])
        .map((matchData) =>
        MatchParticipant.fromJson(matchData as Map<String, dynamic>))
        .toList();
    return HistoryTrip(
      startPoint: (m['start_point'] ?? 'Unknown Start').toString(),
      endPoint: (m['end_point'] ?? 'Unknown End').toString(),
      dateLabel: (m['date_label'] ?? '—').toString(),
      priceLabel: (m['price_label'] ?? '').toString(),
      status: _statusFromServer((m['status'] ?? '').toString()),
      role: widget.role,
      kind: widget.kind,
      gradient: gradient,
      matches: matches,
      extra: m,
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _rows.map(_mapServerRowToHistoryTrip).toList();
    return Column(
      children: [
        if (widget.showStatusChips) ...[
          const SizedBox(height: 8),
          _StatusChips(
              value: _status,
              isDriverOffersTab: _isDriverOffersTab,
              onChanged: (s) {
                setState(() => _status = s);
                _fetch(reset: true);
              }),
          const SizedBox(height: 8),
        ],
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _loading
                ? const _HistorySkeleton()
                : _error != null
                ? _ErrorState(
                message: _error!, onRetry: () => _fetch(reset: true))
                : items.isEmpty
                ? _EmptyState(
                kind: widget.kind,
                role: widget.role,
                isMatchesTab:
                widget.initialStatus == TripStatus.matched)
                : RefreshIndicator(
              onRefresh: () => _fetch(reset: true),
              child: ListView.separated(
                padding:
                const EdgeInsets.fromLTRB(16, 8, 16, 16),
                itemCount: items.length + (_hasMore ? 1 : 0),
                separatorBuilder: (_, __) =>
                const SizedBox(height: 16),
                itemBuilder: (context, i) {
                  if (_hasMore && i == items.length) {
                    return const _PagingSpinner();
                  }
                  return HistoryTripCard(trip: items[i]);
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// --- UPDATED CARD WIDGET ---

class HistoryTripCard extends StatelessWidget {
  final HistoryTrip trip;

  const HistoryTripCard({super.key, required this.trip});

  Future<void> _launchCaller(String phoneNumber, BuildContext context) async {
    final Uri url = Uri.parse('tel:$phoneNumber');
    if (!await launchUrl(url)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not launch dialer for $phoneNumber')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      shadowColor: Colors.black.withOpacity(0.2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTripHeader(),
          if (trip.matches.isNotEmpty) _buildMatchesSection(context),
        ],
      ),
    );
  }

  Widget _buildTripHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(gradient: trip.gradient),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildRouteIndicator(),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(trip.startPoint,
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2.0),
                      child: Text("to",
                          style: GoogleFonts.poppins(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12)),
                    ),
                    Text(trip.endPoint,
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: Colors.white.withOpacity(0.3)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.calendar_today_rounded,
                      color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Text(trip.dateLabel,
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 13)),
                ],
              ),
              Text(trip.priceLabel,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRouteIndicator() {
    return Column(
      children: [
        const Icon(Icons.trip_origin, color: Colors.white, size: 20),
        Container(
          height: 45,
          width: 2,
          color: Colors.white.withOpacity(0.5),
        ),
        const Icon(Icons.location_on, color: Colors.white, size: 20),
      ],
    );
  }

  Widget _buildMatchesSection(BuildContext context) {
    final bool isDriverView = trip.role == Role.driver;

    return Container(
      color: AppRideColors.surfaceContainerLowest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isDriverView ? 'Passenger Manifest' : 'Matched Driver Offers',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: AppRideColors.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: trip.matches.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final participant = trip.matches[index];
              if (isDriverView) {
                // ⬇️ pass header pickup/drop-off as fallbacks
                return _buildPassengerManifestCard(
                  participant,
                  trip.dateLabel,
                  trip.startPoint,
                  trip.endPoint,
                  context,
                );
              } else {
                return _buildDriverProfileCard(participant, trip, context);
              }
            },
          ),
        ],
      ),
    );
  }

  // ✅ UPDATED: accepts fallbackStart/fallbackEnd from header
  Widget _buildPassengerManifestCard(
      MatchParticipant user,
      String dateLabel,
      String fallbackStart,
      String fallbackEnd,
      BuildContext context) {
    final pickup = (user.pickupPoint == null || user.pickupPoint!.trim().isEmpty)
        ? fallbackStart
        : user.pickupPoint!;
    final dropoff = (user.dropoffPoint == null || user.dropoffPoint!.trim().isEmpty)
        ? fallbackEnd
        : user.dropoffPoint!;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppRideColors.primaryColor.withOpacity(0.1),
                child: Text(
                    user.name.isNotEmpty ? user.name[0].toUpperCase() : '?',
                    style: GoogleFonts.poppins(
                        color: AppRideColors.primaryColor,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(user.name,
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold, fontSize: 15))),
            ],
          ),
          const Divider(height: 20),
          _buildDetailRow(
              icon: Icons.calendar_today_rounded,
              title: 'Date & Time :',
              value: dateLabel),
          _buildDetailRow(
              icon: Icons.gps_fixed_rounded,
              title: 'Pickup :',
              value: pickup),
          _buildDetailRow(
              icon: Icons.flag_rounded,
              title: 'Drop-off :',
              value: dropoff),
          _buildDetailRow(
              icon: Icons.phone,
              title: 'Mobile No. :',
              value: user.phone,
              isTappable: true,
              onTap: () => _launchCaller(user.phone, context)),
        ],
      ),
    );
  }

  // --- WIDGET UPDATED ---
  Widget _buildDriverProfileCard(
      MatchParticipant driver, HistoryTrip trip, BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppRideColors.primaryColor.withOpacity(0.1),
                child: Text(
                    driver.name.isNotEmpty
                        ? driver.name[0].toUpperCase()
                        : '?',
                    style: GoogleFonts.poppins(
                        fontSize: 18,
                        color: AppRideColors.primaryColor,
                        fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 12),
              Expanded(
                  child: Text(driver.name,
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold, fontSize: 16))),
              if (driver.price != null)
                Text(
                  driver.price!,
                  style: GoogleFonts.poppins(
                      color: AppRideColors.primaryColor,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
            ],
          ),
          const Divider(height: 24),

          _buildSectionTitle("Trip Details"),
          _buildDetailRow(
              icon: Icons.my_location_rounded,
              title: 'Pickup :',
              value: trip.startPoint),
          _buildDetailRow(
              icon: Icons.flag_rounded, title: 'Drop-off :', value: trip.endPoint),
          _buildDetailRow(
              icon: Icons.calendar_today_rounded,
              title: 'Date & Time :',
              value: trip.dateLabel),
          const SizedBox(height: 8),

          _buildSectionTitle("Vehicle Details"),
          _buildDetailRow(
              icon: Icons.directions_car,
              title: 'Vehicle :',
              value: driver.vehicleName ?? 'N/A'),
          _buildDetailRow(
              icon: Icons.pin, title: 'Plate No. :', value: driver.vehiclePlate ?? 'N/A'),
          const SizedBox(height: 8),

          _buildSectionTitle("Contact & Address"),
          _buildDetailRow(
              icon: Icons.phone,
              title: 'Mobile No. :',
              value: driver.phone,
              isTappable: true,
              onTap: () => _launchCaller(driver.phone, context)),
          // If you want to show driver's address (when passenger view):
          // _buildDetailRow(
          //   icon: Icons.home_work_rounded,
          //   title: 'Address :',
          //   value: driver.address ?? 'N/A',
          // ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            fontSize: 11,
            color: Colors.grey.shade500,
            letterSpacing: 0.5),
      ),
    );
  }

  Widget _buildDetailRow({
    required IconData icon,
    required String title,
    required String value,
    bool isTappable = false,
    VoidCallback? onTap,
  }) {
    final valueStyle = GoogleFonts.poppins(
      color: isTappable ? AppRideColors.primaryColor : AppRideColors.onSurface,
      fontSize: 13,
      fontWeight: isTappable ? FontWeight.w600 : FontWeight.normal,
    );

    final content = Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 18, color: AppRideColors.onSurfaceVariant),
        const SizedBox(width: 12),
        SizedBox(
          width: 90,
          child: Text(
            title,
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppRideColors.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(value, style: valueStyle),
        ),
        if (isTappable)
          Padding(
            padding: const EdgeInsets.only(left: 8.0),
            child: Icon(Icons.call_rounded,
                color: AppRideColors.primaryColor, size: 20),
          ),
      ],
    );

    return InkWell(
      onTap: isTappable ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: content,
      ),
    );
  }
}

// --- UNCHANGED WIDGETS ---
class _StatusChips extends StatelessWidget {
  final TripStatus value;
  final ValueChanged<TripStatus> onChanged;
  final bool isDriverOffersTab;
  const _StatusChips(
      {required this.value,
        required this.onChanged,
        required this.isDriverOffersTab});
  @override
  Widget build(BuildContext context) {
    Widget chip(TripStatus status, String label) {
      final selected = value == status;
      return ChoiceChip(
        label: Text(label, style: GoogleFonts.poppins(fontSize: 13)),
        selected: selected,
        onSelected: (_) => onChanged(status),
        backgroundColor: Colors.white,
        selectedColor: AppRideColors.primaryContainer,
        labelStyle: GoogleFonts.poppins(
            color: selected
                ? AppRideColors.onPrimaryContainer
                : AppRideColors.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
                color: selected
                    ? AppRideColors.primaryColor
                    : Colors.grey.shade300)),
      );
    }

    final chips = isDriverOffersTab
        ? [
      chip(TripStatus.open, 'Open'),
      const SizedBox(width: 8),
      chip(TripStatus.cancelled, 'Cancelled'),
    ]
        : [
      chip(TripStatus.upcoming, 'Upcoming'),
      const SizedBox(width: 8),
      chip(TripStatus.cancelled, 'Cancelled'),
    ];
    return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: chips));
  }
}

class _EmptyState extends StatelessWidget {
  final Kind kind;
  final Role role;
  final bool isMatchesTab;
  const _EmptyState(
      {required this.kind, required this.role, required this.isMatchesTab});
  @override
  Widget build(BuildContext context) {
    final isLift = kind == Kind.lift;
    final icon = isLift ? Icons.add_road_rounded : Icons.local_taxi_rounded;
    final title = role == Role.driver
        ? (isMatchesTab ? 'No matched offers' : 'No open offers yet')
        : (isMatchesTab ? 'No matched requests' : 'No upcoming requests yet');
    return Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, size: 56, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(title,
              style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppRideColors.onSurface)),
          const SizedBox(height: 4),
          Text('Pull down to refresh your trip list.',
              style: GoogleFonts.poppins(
                  color: AppRideColors.onSurfaceVariant, fontSize: 13)),
        ]));
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Center(
        child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(Icons.error_outline_rounded,
                  color: Colors.redAccent, size: 44),
              const SizedBox(height: 12),
              Text('Something went wrong',
                  style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      color: AppRideColors.onSurface,
                      fontSize: 16)),
              const SizedBox(height: 6),
              Text(message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      color: AppRideColors.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppRideColors.primaryColor,
                      foregroundColor: Colors.white)),
            ])));
  }
}

class _HistorySkeleton extends StatelessWidget {
  const _HistorySkeleton();
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 3,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        height: 220,
        decoration: BoxDecoration(
            color: Colors.grey.shade300,
            borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}

class _PagingSpinner extends StatelessWidget {
  const _PagingSpinner();
  @override
  Widget build(BuildContext context) {
    return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
            child: SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(strokeWidth: 2))));
  }
}

class AppRideColors {
  static const Color surfaceContainerLowest = Color(0xFFF7F8FA);
  static const Color surface = Colors.white;
  static const Color onSurface = Color(0xFF1B1C1E);
  static const Color onSurfaceVariant = Color(0xFF636466);
  static const Color primaryColor = Colors.deepPurple;
  static const Color primaryContainer = Color(0xFFEADDFF);
  static const Color onPrimaryContainer = Color(0xFF21005D);
}
