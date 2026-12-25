import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../widgets/map_placeholder.dart';
import 'chat_screen.dart';
import 'review_screen.dart';

/// Accepted booking: estimated arrival, live tracking map,
/// distance remaining, call and chat.
///
/// Real flow: provider phone writes GPS to the booking document every
/// ~10 metres; this screen listens and moves the marker.
/// Demo flow: the provider marker moves towards the user on a timer.
class TrackingScreen extends StatefulWidget {
  const TrackingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends State<TrackingScreen> {
  Timer? _demoMoveTimer;
  double _progress = 0; // 0 = at shop, 1 = reached user (demo)

  @override
  void initState() {
    super.initState();
    // DEMO ONLY: move the provider towards the user.
    _demoMoveTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted) return;
      final state = context.read<AppState>();
      final booking = state.bookingById(widget.bookingId);
      if (booking == null ||
          (booking.status != BookingStatus.accepted &&
              booking.status != BookingStatus.onTheWay)) {
        return;
      }
      final provider = state.providers.firstWhere(
        (p) => p.uid == booking.providerId,
        orElse: () => state.providers.first,
      );
      final startLat = provider.effectiveLat ?? booking.userLat;
      final startLng = provider.effectiveLng ?? booking.userLng;
      final next = (_progress + 0.12).clamp(0, 1).toDouble();
      final markerLat = startLat + (booking.userLat - startLat) * next;
      final markerLng = startLng + (booking.userLng - startLng) * next;
      // Persist the simulated position on the booking so the map
      // state survives leaving and reopening this screen in demo.
      state.updateBooking(
        booking.copyWith(providerLat: markerLat, providerLng: markerLng),
      );
      setState(() => _progress = next);
    });
  }

  @override
  void dispose() {
    _demoMoveTimer?.cancel();
    super.dispose();
  }

  void _markArrived() {
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) return;
    state.updateBooking(booking.copyWith(status: BookingStatus.arrived));
    setState(() => _progress = 1);
  }

  void _completeDemo() {
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) return;
    state.completeBooking(booking.id, 1500);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ReviewScreen(bookingId: widget.bookingId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) {
      return const Scaffold(body: Center(child: Text('Booking not found')));
    }
    final provider = state.providers.firstWhere(
      (p) => p.uid == booking.providerId,
      orElse: () => state.providers.first,
    );

    // Demo marker position between provider shop and user. In live
    // mode this comes from booking.providerLat/Lng written by the
    // provider phone; in demo it is simulated by the timer above.
    final startLat = provider.effectiveLat ?? booking.userLat;
    final startLng = provider.effectiveLng ?? booking.userLng;
    final markerLat = booking.providerLat ??
        (startLat + (booking.userLat - startLat) * _progress);
    final markerLng = booking.providerLng ??
        (startLng + (booking.userLng - startLng) * _progress);
    final remainingKm = booking.distanceKm * (1 - _progress);
    final arrived = booking.status == BookingStatus.arrived ||
        booking.status == BookingStatus.completed ||
        _progress >= 1;
    // Live status the customer asked for: still at shop / on the way
    // / arrived — plus an ETA that counts down as he gets closer.
    final journeyStatus = arrived
        ? 'Arrived — provider is at your location'
        : _progress < 0.15
            ? 'Still at shop — getting ready to leave'
            : 'On the way to you';
    final etaMinutes = booking.estimatedArrivalMinutes ?? 20;
    final etaRemaining = arrived
        ? 0
        : (etaMinutes * (1 - _progress)).ceil().clamp(1, etaMinutes);

    return Scaffold(
      appBar: AppBar(title: const Text('Track Provider')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MapPlaceholder(
            centerLat: booking.userLat,
            centerLng: booking.userLng,
            providerLat: markerLat,
            providerLng: markerLng,
            height: 300,
            label: 'Your location',
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(child: Icon(Icons.handyman)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.providerName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(booking.status.label),
                          ],
                        ),
                      ),
                      Chip(
                        label: Text(
                          arrived ? 'Arrived' : 'ETA $etaRemaining min',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    journeyStatus,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: _progress,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(8),
                    color: const Color(0xFF0B7A5A),
                    backgroundColor: const Color(0xFFE3F2EC),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    arrived
                        ? 'Provider has reached your location.'
                        : '${formatDistance(remainingKm)} remaining - '
                            'visiting charges ${formatRupees(booking.visitingCharges)}',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.call),
                          label: const Text('Call'),
                          // Phone number unlocks after acceptance.
                          onPressed: () => LocationService.instance.callNumber(
                            provider.phone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.chat),
                          label: const Text('Chat'),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(
                                title: booking.providerName,
                                bookingId: booking.id,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (state.isDemoMode) ...[
            const SizedBox(height: 16),
            const Text(
              'Demo controls (in real use the provider taps these):',
              style: TextStyle(fontSize: 12, color: Colors.black54),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: arrived ? null : _markArrived,
                    child: const Text('Provider Arrived'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _completeDemo,
                    child: const Text('Work Done + Paid'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
