import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import 'waiting_screen.dart';

enum _LocationState { detecting, detected, failed }

/// Confirm before sending: automatic GPS location, problem, distance,
/// visiting charges.
///
/// The customer's location is detected automatically from GPS when
/// this screen opens — he does NOT have to type his address. A
/// house/landmark note is optional, only to help the provider find
/// the door. Exact location is shared with the provider only after
/// he accepts (locked flow privacy rule).
class SendRequestScreen extends StatefulWidget {
  const SendRequestScreen({super.key, required this.providerUid});

  final String providerUid;

  @override
  State<SendRequestScreen> createState() => _SendRequestScreenState();
}

class _SendRequestScreenState extends State<SendRequestScreen> {
  final _landmarkController = TextEditingController();
  final _problemController = TextEditingController();
  _LocationState _locationState = _LocationState.detecting;
  Position? _position;

  @override
  void initState() {
    super.initState();
    _detectLocation();
  }

  @override
  void dispose() {
    _landmarkController.dispose();
    _problemController.dispose();
    super.dispose();
  }

  /// Auto-detect GPS. On success the detected coordinates become the
  /// booking location and distance/charges recompute immediately.
  Future<void> _detectLocation() async {
    setState(() => _locationState = _LocationState.detecting);
    try {
      final position = await LocationService.instance.currentPosition();
      if (!mounted) return;
      if (position == null) {
        setState(() => _locationState = _LocationState.failed);
        return;
      }
      context.read<AppState>().setUserLocation(
            position.latitude,
            position.longitude,
          );
      setState(() {
        _position = position;
        _locationState = _LocationState.detected;
      });
    } catch (_) {
      if (mounted) setState(() => _locationState = _LocationState.failed);
    }
  }

  Future<void> _turnOnLocation() async {
    await LocationService.instance.openLocationSettings();
    await _detectLocation();
  }

  void _send() {
    final state = context.read<AppState>();
    final provider = state.providers.firstWhere(
      (p) => p.uid == widget.providerUid,
    );
    final landmark = _landmarkController.text.trim();
    final address = landmark.isNotEmpty
        ? landmark
        : _locationState == _LocationState.detected
            ? 'Current GPS location'
            : 'Abbottabad (location not detected)';
    final booking = state.createRequest(
      provider: provider,
      address: address,
      problem: _problemController.text.trim(),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => WaitingScreen(bookingId: booking.id)),
    );
  }

  Widget _locationCard(AppState state) {
    final (icon, title, subtitle, color) = switch (_locationState) {
      _LocationState.detecting => (
          Icons.gps_not_fixed,
          'Detecting your location...',
          'Please wait, GPS is finding where you are.',
          AppTheme.primaryDark,
        ),
      _LocationState.detected => (
          Icons.gps_fixed,
          'Location detected automatically',
          'Lat ${_position!.latitude.toStringAsFixed(5)}, '
              'Lng ${_position!.longitude.toStringAsFixed(5)} '
              '(accuracy about ${_position!.accuracy.round()} m). '
              'You do not need to write your address.',
          AppTheme.available,
        ),
      _LocationState.failed => (
          Icons.location_off,
          'Could not detect your location',
          'Turn on location and tap Refresh for exact distance. '
              'You can still send the request; Abbottabad centre '
              'will be used as the fallback location.',
          AppTheme.busy,
        ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (_locationState == _LocationState.detecting)
                  const SizedBox(
                    height: 24,
                    width: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                else
                  Icon(icon, color: color, size: 26),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Your location (automatic)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Refresh location',
                  onPressed: _locationState == _LocationState.detecting
                      ? null
                      : _detectLocation,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(fontWeight: FontWeight.w700, color: color),
            ),
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(fontSize: 13)),
            if (_locationState == _LocationState.failed) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.location_on),
                label: const Text('Turn on location'),
                onPressed: _turnOnLocation,
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final provider = state.providers.firstWhere(
      (p) => p.uid == widget.providerUid,
    );
    // Recomputed on every build, so it updates as soon as GPS
    // detection sets the real user location.
    final distance = state.distanceTo(provider);
    final charges = visitingCharges(distance);
    final eta = estimatedArrivalMinutes(distance);
    final detecting = _locationState == _LocationState.detecting;

    return Scaffold(
      appBar: AppBar(title: const Text('Send Request')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.handyman)),
              title: Text(provider.name),
              subtitle: Text(
                '${provider.area} - ${formatDistance(distance)} away - '
                'approx. $eta min',
              ),
              trailing: Text(
                'Visit\n${formatRupees(charges)}',
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0E7C5B),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          _locationCard(state),
          const SizedBox(height: 14),
          TextField(
            controller: _landmarkController,
            decoration: const InputDecoration(
              labelText: 'House / landmark (optional)',
              hintText: 'e.g. Green gate near the mosque — only if helpful',
              prefixIcon: Icon(Icons.home),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _problemController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'What work do you need? (optional)',
              hintText: 'e.g. Beard + haircut at home',
              prefixIcon: Icon(Icons.description),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_camera),
            label: const Text('Add problem photo (optional)'),
            onPressed: () {
              // Real flow: image_picker -> Firebase Storage -> URL in
              // booking.problemPhotoUrl. Demo just confirms the tap.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Photo upload connects with Firebase Storage.'),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Your exact location and phone number are shared only '
              'after the provider accepts. He gets 3 minutes to '
              'accept or reject. Visiting charges are one-time; '
              'work price is agreed face to face.',
              style: TextStyle(fontSize: 13),
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            icon: Icon(detecting ? Icons.gps_not_fixed : Icons.send),
            label: Text(detecting ? 'Detecting location...' : 'Send Request'),
            onPressed: detecting ? null : _send,
          ),
        ],
      ),
    );
  }
}
