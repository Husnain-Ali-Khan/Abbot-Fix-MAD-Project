import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// 3-minute waiting screen with countdown and Cancel button.
///
/// Real flow: this screen listens to the booking document in Firestore.
/// Provider accepts -> tracking screen. Rejects -> rejection message.
/// Countdown reaches zero -> request expires automatically.
///
/// Demo flow: the provider "accepts" after 6 seconds so the full
/// journey can be shown without a second phone. Demo buttons also
/// let you simulate rejection immediately.
class WaitingScreen extends StatefulWidget {
  const WaitingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  Timer? _timer;
  Timer? _demoAcceptTimer;
  Duration _remaining = AppConstants.requestWindow;
  bool _finished = false;
  bool _accepted = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finished) return;
      setState(() {
        _remaining -= const Duration(seconds: 1);
        if (_remaining <= Duration.zero) {
          _remaining = Duration.zero;
          _expire();
        }
      });
    });
    // DEMO ONLY: simulate provider accepting after 6 seconds.
    _demoAcceptTimer = Timer(const Duration(seconds: 6), () {
      if (mounted && !_finished) _accept(etaMinutes: 20);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _demoAcceptTimer?.cancel();
    super.dispose();
  }

  void _accept({required int etaMinutes}) {
    _finished = true;
    _timer?.cancel();
    _demoAcceptTimer?.cancel();
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) return;
    state.updateBooking(
      booking.copyWith(
        status: BookingStatus.accepted,
        estimatedArrivalMinutes: etaMinutes,
      ),
    );
    // Do NOT auto-open tracking: the customer now sees an explicit
    // "Track Provider" button (the accepted state below), so the
    // live map is one clear tap away and never a surprise jump.
    if (mounted) setState(() => _accepted = true);
  }

  void _reject() {
    _finished = true;
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking != null) {
      state.updateBooking(booking.copyWith(status: BookingStatus.rejected));
    }
    _showClosedDialog(
      title: 'Request rejected',
      message:
          'The provider cannot come right now. '
          'Please look for someone else.',
    );
  }

  void _expire() {
    if (_finished) return;
    _finished = true;
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking != null) {
      state.updateBooking(booking.copyWith(status: BookingStatus.expired));
    }
    _showClosedDialog(
      title: 'No response',
      message:
          'The provider did not respond in 3 minutes, so the '
          'request was cancelled automatically. Try another provider.',
    );
  }

  void _cancel() {
    _finished = true;
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking != null) {
      state.updateBooking(booking.copyWith(status: BookingStatus.cancelled));
    }
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _showClosedDialog({required String title, required String message}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Find Another Provider'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final booking = state.bookingById(widget.bookingId);
    final progress =
        _remaining.inSeconds / AppConstants.requestWindow.inSeconds;

    if (_accepted && booking != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Request accepted')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                height: 96,
                width: 96,
                decoration: const BoxDecoration(
                  color: Color(0xFFE3F2EC),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 56,
                  color: Color(0xFF0B7A5A),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '${booking.providerName} accepted your request',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'ETA ${booking.estimatedArrivalMinutes ?? 20} minutes. '
                'Track him live on the map until he arrives.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                child: TrackProviderButton(bookingId: widget.bookingId),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () =>
                    Navigator.of(context).popUntil((route) => route.isFirst),
                child: const Text('Back to Home'),
              ),
              const Spacer(),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Waiting for provider')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 170,
                  width: 170,
                  child: CircularProgressIndicator(
                    value: progress.clamp(0, 1),
                    strokeWidth: 10,
                    color: const Color(0xFF0E7C5B),
                    backgroundColor: const Color(0xFFE6F2ED),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      formatCountdown(_remaining),
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text('remaining'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 28),
            Text(
              'Request sent to ${booking?.providerName ?? 'provider'}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            const Text(
              'His phone is ringing. If he does not accept or reject '
              'in 3 minutes, the request cancels automatically.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const Spacer(),
            if (state.isDemoMode) ...[
              const Text(
                'Demo controls (provider auto-accepts in 6 seconds):',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _accept(etaMinutes: 15),
                      child: const Text('Simulate Accept'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _reject,
                      child: const Text('Simulate Reject'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            OutlinedButton.icon(
              icon: const Icon(Icons.close, color: Colors.red),
              label: const Text(
                'Cancel Request',
                style: TextStyle(color: Colors.red),
              ),
              onPressed: _cancel,
            ),
          ],
        ),
      ),
    );
  }
}
