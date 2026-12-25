import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/notification_service.dart';
import 'active_job_screen.dart';

/// Reject button style, pinned explicitly: red background with
/// white text. The old style set only white foreground + white
/// border, so it inherited the theme's WHITE outlined-button
/// background and rendered white-on-white (invisible label).
ButtonStyle get rejectRequestButtonStyle => OutlinedButton.styleFrom(
      backgroundColor: const Color(0xFFDC2626),
      foregroundColor: Colors.white,
      disabledBackgroundColor: const Color(0xFF991B1B),
      disabledForegroundColor: Colors.white,
      iconColor: Colors.white,
      disabledIconColor: Colors.white,
      side: const BorderSide(color: Colors.white, width: 1.5),
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

/// Incoming booking request: loud alert, 3-minute countdown,
/// Accept with ETA confirmation, or Reject.
///
/// Before accepting, the provider sees service, area, distance and
/// visiting charges - NOT the customer's exact house pin or phone.
class IncomingRequestScreen extends StatefulWidget {
  const IncomingRequestScreen({super.key, required this.bookingId});

  /// The real customer booking this screen answers. Accept/reject
  /// here updates that booking, so the customer sees the result.
  final String bookingId;

  @override
  State<IncomingRequestScreen> createState() => _IncomingRequestScreenState();
}

class _IncomingRequestScreenState extends State<IncomingRequestScreen> {
  Timer? _timer;
  int _etaMinutes = 20;
  bool _answered = false;
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    final booking = _appState.bookingById(widget.bookingId);
    // Insistent alert: loud notification with sound every 2 seconds
    // until the provider accepts, rejects, or the window times out.
    // (True phone-call-style ringing is not available from Flutter
    // alone — see NotificationService.)
    NotificationService.instance.startRepeatingRequestAlert(
      bookingId: widget.bookingId,
      serviceName: booking == null
          ? 'Service'
          : (_appState.serviceById(booking.serviceId)?.name ??
              booking.serviceId),
      area: 'Abbottabad',
      visitingCharges: booking?.visitingCharges ?? 0,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _answered) return;
      final current = _appState.bookingById(widget.bookingId);
      if (current != null &&
          current.status == BookingStatus.pending &&
          current.isExpired) {
        _expire();
        return;
      }
      setState(() {});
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
    _appState.acceptBooking(widget.bookingId, _etaMinutes);
    await NotificationService.instance.cancelRequestAlerts();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ActiveJobScreen(bookingId: widget.bookingId),
      ),
    );
  }

  Future<void> _reject() async {
    _answered = true;
    _appState.rejectBooking(widget.bookingId);
    await NotificationService.instance.cancelRequestAlerts();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Request rejected.')));
    Navigator.of(context).pop();
  }

  void _expire() {
    if (_answered) return;
    _answered = true;
    _appState.expireRequest(widget.bookingId);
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
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) {
      return const Scaffold(body: Center(child: Text('Booking not found')));
    }
    final charges = booking.visitingCharges;
    final remaining = booking.timeLeftToRespond;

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
                formatCountdown(remaining),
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
                        value: state.serviceById(booking.serviceId)?.name ??
                            booking.serviceId,
                      ),
                      _Row(
                        icon: Icons.person,
                        label: 'Customer',
                        value: booking.userName,
                      ),
                      _Row(
                        icon: Icons.description,
                        label: 'Work',
                        value: booking.problem.isEmpty
                            ? 'Service at home'
                            : booking.problem,
                      ),
                      const _Row(
                        icon: Icons.location_on,
                        label: 'Area',
                        value: 'Abbottabad',
                      ),
                      _Row(
                        icon: Icons.route,
                        label: 'Distance',
                        value: formatDistance(booking.distanceKm),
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
                    child: OutlinedButton.icon(
                      style: rejectRequestButtonStyle,
                      onPressed: _reject,
                      icon: const Icon(Icons.close, color: Colors.white),
                      label: const Text(
                        'Reject',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF095C43),
                        disabledBackgroundColor: const Color(0xFFD1FAE5),
                        disabledForegroundColor: const Color(0xFF064E3B),
                        iconColor: const Color(0xFF095C43),
                        minimumSize: const Size.fromHeight(52),
                        textStyle: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: _accept,
                      icon: const Icon(
                        Icons.check,
                        color: Color(0xFF095C43),
                      ),
                      label: const Text(
                        'Accept Request',
                        style: TextStyle(
                          color: Color(0xFF095C43),
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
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
