import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/session_menu.dart';

/// 3-minute waiting screen with countdown and Cancel button.
///
/// The screen watches the one shared booking:
/// - provider accepts -> accepted state with Track Provider button
/// - provider rejects / countdown ends -> closed message
/// - customer presses BACK or Cancel while still waiting -> the
///   request is CANCELLED and the provider is freed, so he is not
///   stuck Busy forever and can be requested again.
/// - "Switch to provider" (demo) leaves WITHOUT cancelling, so on
///   one phone you can accept the request as that provider.
class WaitingScreen extends StatefulWidget {
  const WaitingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<WaitingScreen> createState() => _WaitingScreenState();
}

class _WaitingScreenState extends State<WaitingScreen> {
  Timer? _timer;
  late final AppState _appState;
  bool _leavingForRoleSwitch = false;
  bool _dialogShown = false;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final booking = _appState.bookingById(widget.bookingId);
      if (booking != null &&
          booking.status == BookingStatus.pending &&
          booking.isExpired) {
        _appState.expireRequest(widget.bookingId);
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Safety net: if this screen goes away while the request is
    // still pending (back button, swipe, any route removal), cancel
    // it and free the provider — unless we deliberately switched to
    // the provider side to answer it.
    if (!_leavingForRoleSwitch) {
      _appState.cancelRequest(widget.bookingId);
    }
    super.dispose();
  }

  void _cancel() {
    context.read<AppState>().cancelRequest(widget.bookingId);
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _switchToProvider() {
    final state = context.read<AppState>();
    final booking = state.bookingById(widget.bookingId);
    if (booking == null) return;
    final provider = state.providerById(booking.providerId);
    if (provider == null) return;
    _leavingForRoleSwitch = true;
    state.switchToProvider(provider);
    goHomeForRole(context);
  }

  void _showClosedDialog({required String title, required String message}) {
    if (_dialogShown) return;
    _dialogShown = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final booking = state.bookingById(widget.bookingId);

    if (booking == null) {
      return const Scaffold(body: Center(child: Text('Booking not found')));
    }

    if (booking.status == BookingStatus.rejected) {
      _showClosedDialog(
        title: 'Request rejected',
        message: 'The provider cannot come right now. '
            'Please look for someone else.',
      );
    } else if (booking.status == BookingStatus.expired) {
      _showClosedDialog(
        title: 'No response',
        message: 'The provider did not respond in 3 minutes, so the '
            'request was cancelled automatically. Try another provider.',
      );
    }

    final accepted = booking.status == BookingStatus.accepted ||
        booking.status == BookingStatus.onTheWay ||
        booking.status == BookingStatus.arrived;

    if (accepted) {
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

    final remaining = booking.timeLeftToRespond;
    final progress = remaining.inSeconds / AppConstants.requestWindow.inSeconds;

    // Back while waiting = cancel + free the provider (dispose also
    // enforces this). PopScope makes the intent explicit.
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && !_leavingForRoleSwitch) {
          state.cancelRequest(widget.bookingId);
        }
      },
      child: Scaffold(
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
                        formatCountdown(remaining),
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
                'Request sent to ${booking.providerName}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'His phone is ringing. If he does not accept or reject '
                'in 3 minutes, the request cancels automatically. '
                'Going back cancels it now and frees the provider.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
              const Spacer(),
              if (state.isDemoMode) ...[
                const Text(
                  'Demo: answer this request on this same phone, '
                  'or simulate the answer:',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.swap_horiz),
                    label: Text(
                      'Switch to ${booking.providerName} to accept',
                    ),
                    onPressed: _switchToProvider,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () =>
                            state.acceptBooking(widget.bookingId, 15),
                        child: const Text('Simulate Accept'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => state.rejectBooking(widget.bookingId),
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
      ),
    );
  }
}
