import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../network/rest_api.dart';
import '../../ride_dashboard_screen.dart';
import 'package:vlx_property/network/api_ride_lift.dart' as api;

class LiftOfferDetailsScreen extends StatefulWidget {
  final int? offerId;
  final api.LiftOffer? offer; // optional prefilled object from list

  const LiftOfferDetailsScreen({super.key, this.offerId, this.offer})
      : assert(offerId != null || offer != null,
  'Pass either offerId or offer');

  @override
  State<LiftOfferDetailsScreen> createState() => _LiftOfferDetailsScreenState();
}

class _LiftOfferDetailsScreenState extends State<LiftOfferDetailsScreen> {
  api.LiftOffer? _offer;
  bool _loading = true;
  String? _error;

  final TextEditingController _seatsCtrl = TextEditingController(text: '1');
  final TextEditingController _noteCtrl  = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _seatsCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _loading = true;
      _error = null;
      _offer = widget.offer;
    });
    try {
      if (_offer == null && widget.offerId != null) {
        final fresh = await liftOfferDetails(widget.offerId!);
        if (!mounted) return;
        // setState(() => _offer = fresh);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _requestSeats() async {
    final seats = int.tryParse(_seatsCtrl.text.trim());
    if (seats == null || seats <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter valid seats')),
      );
      return;
    }
    if (_offer == null) return;

    if (seats > _offer!.seatsLeft) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Only ${_offer!.seatsLeft} seats left')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await liftRequestSeat(
        offerId: _offer!.id,
        seats: seats,
        note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seat request sent to driver')),
      );
      Navigator.pop(context, true); // return success
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Request failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppRideColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppRideColors.surface,
        foregroundColor: AppRideColors.onSurface,
        centerTitle: true,
        elevation: 0,
        title: Text('Lift Details',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Reload',
            onPressed: _loading ? null : _init,
          ),
        ],
      ),
      body: _loading
          ? const _Skeleton()
          : _error != null
          ? _errorBox(_error!)
          : _content(),
    );
  }

  Widget _content() {
    final o = _offer!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        _header(o),
        const SizedBox(height: 14),
        _facts(o),
        if (o.notes?.isNotEmpty == true) ...[
          const SizedBox(height: 12),
          _notes(o.notes!),
        ],
        const SizedBox(height: 16),
        _requestBox(o),
      ],
    );
  }

  Widget _header(api.LiftOffer o) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFF7E57C2), Color(0xFF5E35B1)]),
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.add_road_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${o.startCity ?? 'Start'} → ${o.endCity ?? 'End'}',
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 4),
                Text(_dtLabel(o.departureTime),
                    style: GoogleFonts.poppins(color: Colors.white.withOpacity(0.95))),
              ],
            ),
          ),
          Text('₹${o.pricePerSeat.toStringAsFixed(0)}/seat',
              style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _facts(api.LiftOffer o) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(
          children: [
            _row(icon: Icons.route_rounded,
                label: 'Route',
                value:
                'From: ${o.startCity ?? '${o.startLat.toStringAsFixed(3)}, ${o.startLng.toStringAsFixed(3)}'}\n'
                    'To:     ${o.endCity ?? '${o.endLat.toStringAsFixed(3)}, ${o.endLng.toStringAsFixed(3)}'}'),
            const Divider(height: 18),
            _row(icon: Icons.schedule_rounded,
                label: 'Departure',
                value: _dtLabel(o.departureTime)),
            const Divider(height: 18),
            _row(icon: Icons.event_seat_rounded,
                label: 'Seats',
                value: '${o.seatsLeft}/${o.seatsTotal} available'),
            if (o.driverName != null || o.vehicleLabel != null) ...[
              const Divider(height: 18),
              _row(
                icon: Icons.badge_rounded,
                label: 'Driver',
                value:
                '${o.driverName ?? ''}${o.driverName != null && o.vehicleLabel != null ? ' • ' : ''}${o.vehicleLabel ?? ''}',
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _row({required IconData icon, required String label, required String value}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppRideColors.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: GoogleFonts.poppins(
                      color: AppRideColors.onSurfaceVariant, fontSize: 13)),
              const SizedBox(height: 2),
              Text(value,
                  style: GoogleFonts.poppins(
                      color: AppRideColors.onSurface, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _notes(String notes) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.notes_rounded, color: AppRideColors.onSurfaceVariant),
            const SizedBox(width: 10),
            Expanded(
              child: Text(notes, style: GoogleFonts.poppins()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _requestBox(api.LiftOffer o) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Request seats', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            Row(
              children: [
                Flexible(
                  child: TextFormField(
                    controller: _seatsCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Seats',
                      prefixIcon: const Icon(Icons.event_seat_rounded, color: AppRideColors.primaryColor),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text('x  ₹${o.pricePerSeat.toStringAsFixed(0)}',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _noteCtrl,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Note (optional)',
                prefixIcon: const Icon(Icons.chat_bubble_outline_rounded, color: AppRideColors.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _submitting ? null : _requestSeats,
                icon: _submitting
                    ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send_rounded),
                label: Text(_submitting ? 'Sending...' : 'Send Request',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppRideColors.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBox(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Text('Error: $msg', style: GoogleFonts.poppins(color: Colors.red)),
      ),
    );
  }

  String _dtLabel(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} • $hh:$mm';
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: List.generate(5, (i) {
        return Container(
          height: i == 0 ? 88 : 96,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(16),
          ),
        );
      }),
    );
  }
}
