import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/notification_service.dart';
import 'active_job_screen.dart';

/// Incoming booking request: loud alert, 3-minute countdown,
/// Accept with ETA confirmation, or Reject.
///
/// Before accepting, the provider sees service, area, distance and
/// visiting charges - NOT the customer's exact house pin or phone.
class IncomingRequestScreen extends StatefulWidget {
  const IncomingRequestScreen({super.key});

  @override
  State<IncomingRequestScreen> createState() => _IncomingRequestScreenState();
}

class _IncomingRequestScreenState extends State<IncomingRequestScreen> {
  Timer? _timer;
  Duration _remaining = AppConstants.requestWindow;
  int _etaMinutes = 20;
  bool _answered = false;

  // Demo request details. Real flow reads these from the booking doc.
  static const double _distanceKm = 2.3;
  static const String _area = 'Mandian';
  static const String _problem = 'Beard + haircut at home';

  @override
  void initState() {
    super.initState();
    // Insistent alert: loud notification with sound every 2 seconds
    // until the provider accepts, rejects, or the window times out.
    // (True phone-call-style ringing is not available from Flutter
    // alone — see NotificationService.)
    NotificationService.instance.startRepeatingRequestAlert(
      bookingId: 'demo-incoming',
      serviceName: 'Barber',
      area: _area,
      visitingCharges: visitingCharges(_distanceKm),
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _answered) return;
      setState(() {
        _remaining -= const Duration(seconds: 1);
        if (_remaining <= Duration.zero) {
          _remaining = Duration.zero;
          _expire();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    // If the screen goes away without an answer, stop the alert so
    // the phone does not keep sounding every 2 seconds.
    if (!_answered) {
      NotificationService.instance.cancelRequestAlerts();
    }
    super.dispose();
  }

  Future<void> _accept() async {
    _answered = true;
    await NotificationService.instance.cancelRequestAlerts();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ActiveJobScreen(etaMinutes: _etaMinutes),
      ),
    );
  }

  Future<void> _reject() async {
    _answered = true;
    await NotificationService.instance.cancelRequestAlerts();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Request rejected.')));
    Navigator.of(context).pop();
  }

  void _expire() {
    if (_answered) return;
    _answered = true;
    NotificationService.instance.cancelRequestAlerts();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Request expired'),
        content: const Text(
          'You did not respond in 3 minutes, so this request was '
          'cancelled automatically.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final charges = visitingCharges(_distanceKm);

    return Scaffold(
      backgroundColor: const Color(0xFF095C43),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const Icon(
                Icons.notifications_active,
                size: 64,
                color: Colors.white,
              ),
              const SizedBox(height: 14),
              const Text(
                'New Booking Request',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                formatCountdown(_remaining),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 44,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'to accept or reject',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 28),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _Row(
                        icon: Icons.content_cut,
                        label: 'Service',
                        value:
                            state
                                .serviceById(state.myProviderProfile.serviceId)
                                ?.name ??
                            'Barber',
                      ),
                      const _Row(
                        icon: Icons.description,
                        label: 'Work',
                        value: _problem,
                      ),
                      const _Row(
                        icon: Icons.location_on,
                        label: 'Area',
                        value: '$_area, Abbottabad',
                      ),
                      _Row(
                        icon: Icons.route,
                        label: 'Distance',
                        value: formatDistance(_distanceKm),
                      ),
                      _Row(
                        icon: Icons.payments,
                        label: 'Visiting charges',
                        value: formatRupees(charges),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Exact address and phone number unlock '
                        'after you accept.',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'I will reach in:',
                style: TextStyle(color: Colors.white, fontSize: 15),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                children: [
                  for (final eta in [15, 20, 30])
                    ChoiceChip(
                      label: Text('$eta min'),
                      selected: _etaMinutes == eta,
                      onSelected: (_) => setState(() => _etaMinutes = eta),
                    ),
                ],
              ),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white),
                      ),
                      onPressed: _reject,
                      child: const Text('Reject'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF095C43),
                      ),
                      onPressed: _accept,
                      child: const Text('Accept Request'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(0xFF0E7C5B)),
          const SizedBox(width: 10),
          SizedBox(
            width: 130,
            child: Text(label, style: const TextStyle(color: Colors.black54)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
