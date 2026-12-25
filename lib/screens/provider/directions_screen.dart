import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/map_placeholder.dart';
import '../user/chat_screen.dart';

/// In-app navigation for an accepted job: the provider sees the
/// customer pin, his own pin and the route line between them inside
/// AbbotFix, with distance, ETA, Call/Chat and the journey button.
///
/// Honest boundary: the in-app route is a straight line in demo mode
/// (placeholder map, no Google Maps API key / Directions API yet).
/// Real road route + turn-by-turn comes in real/live mode; until
/// then the secondary "Open in Google Maps" button gives real road
/// navigation in the Google Maps app. Live GPS tracking of the
/// provider also waits for real mode (Husnain's decision).
class DirectionsScreen extends StatefulWidget {
  const DirectionsScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<DirectionsScreen> createState() => _DirectionsScreenState();
}

class _DirectionsScreenState extends State<DirectionsScreen> {
  double? _myLat;
  double? _myLng;
  bool _detecting = false;

  @override
  void initState() {
    super.initState();
    // Only auto-detect when we have no provider position at all.
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    final provider =
        booking == null ? null : state.providerById(booking.providerId);
    final hasPosition =
        booking?.providerLat != null || provider?.effectiveLat != null;
    if (!hasPosition) {
      _detectMyLocation();
    }
  }

  Future<void> _detectMyLocation() async {
    setState(() => _detecting = true);
    try {
      final position = await LocationService.instance.currentPosition();
      if (!mounted) return;
      setState(() {
        _detecting = false;
        if (position != null) {
          _myLat = position.latitude;
          _myLng = position.longitude;
        }
      });
    } catch (_) {
      if (mounted) setState(() => _detecting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) {
      return const Scaffold(body: Center(child: Text('Booking not found')));
    }
    final provider = state.providerById(booking.providerId);
    final providerLat = booking.providerLat ?? provider?.effectiveLat ?? _myLat;
    final providerLng = booking.providerLng ?? provider?.effectiveLng ?? _myLng;
    final distance = (providerLat != null && providerLng != null)
        ? distanceKmBetween(
            providerLat,
            providerLng,
            booking.userLat,
            booking.userLng,
          )
        : booking.distanceKm;
    final eta =
        booking.estimatedArrivalMinutes ?? estimatedArrivalMinutes(distance);
    final status = booking.status;

    return Scaffold(
      appBar: AppBar(title: const Text('Directions')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MapPlaceholder(
            centerLat: booking.userLat,
            centerLng: booking.userLng,
            providerLat: providerLat,
            providerLng: providerLng,
            height: 340,
            label: 'Customer',
            providerLabel: 'You',
            showRoute: true,
          ),
          const SizedBox(height: 8),
          const Text(
            'In-app route is a straight line in demo mode. '
            'Real road route comes with the Maps/Directions API '
            'in real mode — or use Open in Google Maps below.',
            style: TextStyle(fontSize: 12, color: Colors.black54),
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
                      const CircleAvatar(child: Icon(Icons.person)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              booking.userName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(booking.address),
                          ],
                        ),
                      ),
                      Chip(label: Text(status.label)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.route,
                        size: 20,
                        color: AppTheme.primaryDark,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${formatDistance(distance)} away - '
                        'approx. $eta min',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Detect my location',
                        onPressed: _detecting ? null : _detectMyLocation,
                        icon: _detecting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CenteredActionRow(
                    actions: [
                      CenteredActionButton(
                        icon: Icons.call,
                        label: 'Call',
                        onPressed: () => LocationService.instance.callNumber(
                          booking.userPhone,
                        ),
                      ),
                      CenteredActionButton(
                        icon: Icons.chat,
                        label: 'Chat',
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatScreen(
                              title: booking.userName,
                              bookingId: booking.id,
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
          const SizedBox(height: 20),
          if (status == BookingStatus.accepted)
            ElevatedButton.icon(
              icon: const Icon(Icons.directions_bike),
              label: const Text('Start Journey'),
              onPressed: () => state.startJourney(booking.id),
            ),
          if (status == BookingStatus.onTheWay)
            ElevatedButton.icon(
              icon: const Icon(Icons.location_on),
              label: const Text('I Have Arrived'),
              onPressed: () => state.markArrived(booking.id),
            ),
          if (status == BookingStatus.arrived)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceTint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: AppTheme.primaryDark),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You have arrived. Go back to Active Job to '
                      'enter the amount and complete the work.',
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open in Google Maps'),
            onPressed: () => LocationService.instance.openDirections(
              booking.userLat,
              booking.userLng,
              label: 'Customer',
            ),
          ),
        ],
      ),
    );
  }
}
