import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../services/app_state.dart';
import '../../services/location_service.dart';
import '../../widgets/map_placeholder.dart';
import '../user/chat_screen.dart';

/// Active job flow: Start Journey (live location sharing begins)
/// -> Arrived (sharing stops) -> Work Completed with amount received.
///
/// Amount entry is compulsory: it feeds the revenue record and
/// monthly sales chart.
class ActiveJobScreen extends StatefulWidget {
  const ActiveJobScreen({super.key, required this.bookingId});

  /// The accepted booking. Every step here (journey, arrived,
  /// completed + amount) updates that booking for the customer,
  /// provider earnings and admin revenue.
  final String bookingId;

  @override
  State<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends State<ActiveJobScreen> {
  final _amountController = TextEditingController();
  String? _error;

  void _complete() {
    final amount = int.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter the amount received to complete.');
      return;
    }
    context.read<AppState>().completeBooking(widget.bookingId, amount);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Job completed'),
        content: Text(
          'Amount received Rs. $amount saved to your earnings record. '
          'The customer will now rate your work.',
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
            child: const Text('Back to Dashboard'),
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
    final status = booking.status;
    return Scaffold(
      appBar: AppBar(title: const Text('Active Job')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          MapPlaceholder(
            centerLat: booking.userLat,
            centerLng: booking.userLng,
            providerLat: status == BookingStatus.onTheWay
                ? booking.userLat - 0.01
                : null,
            providerLng: status == BookingStatus.onTheWay
                ? booking.userLng - 0.01
                : null,
            height: 260,
            label: 'Customer location',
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
                            Text(
                              '${booking.address} - ETA '
                              '${booking.estimatedArrivalMinutes ?? 20} min',
                            ),
                          ],
                        ),
                      ),
                      Chip(label: Text(status.label)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Work: ${booking.problem.isEmpty ? 'Service at home' : booking.problem}',
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.directions),
                          label: const Text('Directions'),
                          onPressed: () =>
                              LocationService.instance.openDirections(
                            booking.userLat,
                            booking.userLng,
                            label: 'Customer',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.call),
                          label: const Text('Call'),
                          onPressed: () => LocationService.instance.callNumber(
                            booking.userPhone,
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
                                title: booking.userName,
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
          const SizedBox(height: 20),
          if (status == BookingStatus.accepted)
            ElevatedButton.icon(
              icon: const Icon(Icons.directions_bike),
              label: const Text('Start Journey (share live location)'),
              onPressed: () => state.startJourney(booking.id),
            ),
          if (status == BookingStatus.onTheWay) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F2ED),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Icon(Icons.my_location, color: Color(0xFF0E7C5B)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Live location is being shared with the customer. '
                      'Keep the app open during the journey.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              icon: const Icon(Icons.location_on),
              label: const Text('I Have Arrived'),
              onPressed: () => state.markArrived(booking.id),
            ),
          ],
          if (status == BookingStatus.arrived) ...[
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount received (Rs.)',
                hintText: 'e.g. 1500',
                prefixIcon: Icon(Icons.payments),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.check_circle),
              label: const Text('Work Completed'),
              onPressed: _complete,
            ),
          ],
        ],
      ),
    );
  }
}
