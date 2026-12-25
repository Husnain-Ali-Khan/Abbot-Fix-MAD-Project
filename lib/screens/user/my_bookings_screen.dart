import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../models/complaint.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/loading_overlay.dart';
import 'tracking_screen.dart';

/// Customer booking history with status and complaint option.
class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final bookings = state.bookings;
    final dateFormat = DateFormat('d MMM yyyy, h:mm a');

    return Scaffold(
      appBar: AppBar(title: const Text('My Bookings')),
      body: Column(
        children: [
          const DemoModeBanner(),
          Expanded(
            child: bookings.isEmpty
                ? const Center(child: Text('No bookings yet.'))
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    itemCount: bookings.length,
                    itemBuilder: (context, index) {
                      final booking = bookings[index];
                      final service =
                          state.serviceById(booking.serviceId)?.name ??
                          booking.serviceId;
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '$service - ${booking.providerName}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                  Chip(
                                    label: Text(booking.status.label),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              if (booking.problem.isNotEmpty)
                                Text(booking.problem),
                              Text(
                                '${booking.address}\n'
                                '${booking.createdAt == null ? '' : dateFormat.format(booking.createdAt!)}',
                                style: TextStyle(color: Colors.grey.shade700),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Text(
                                    'Visit ${formatRupees(booking.visitingCharges)}',
                                  ),
                                  if (booking.amountPaid != null) ...[
                                    const SizedBox(width: 14),
                                    Text(
                                      'Paid ${formatRupees(booking.amountPaid!)}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                  const Spacer(),
                                  if (booking.status ==
                                          BookingStatus.accepted ||
                                      booking.status ==
                                          BookingStatus.onTheWay ||
                                      booking.status == BookingStatus.arrived)
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.location_on,
                                        size: 17,
                                      ),
                                      label: const Text('Track Provider'),
                                      onPressed: () => pushWithLoading(
                                        context,
                                        TrackingScreen(
                                          bookingId: booking.id,
                                        ),
                                        label: 'Opening live tracking...',
                                      ),
                                    ),
                                  if (booking.status == BookingStatus.completed)
                                    TextButton.icon(
                                      icon: const Icon(
                                        Icons.report_problem,
                                        size: 17,
                                      ),
                                      label: const Text('Complaint'),
                                      onPressed: () =>
                                          _complaintDialog(context, booking.id),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  void _complaintDialog(BuildContext context, String bookingId) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('File a complaint'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'What went wrong?'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final state = context.read<AppState>();
              final booking = state.bookingById(bookingId);
              if (booking != null) {
                state.complaints = [
                  Complaint(
                    id: 'complaint-${DateTime.now().millisecondsSinceEpoch}',
                    userId: booking.userId,
                    providerId: booking.providerId,
                    bookingId: booking.id,
                    userName: state.userName.isEmpty
                        ? 'Customer'
                        : state.userName,
                    providerName: booking.providerName,
                    reason: 'Customer complaint',
                    description: controller.text.trim(),
                    createdAt: DateTime.now(),
                  ),
                  ...state.complaints,
                ];
              }
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Complaint sent to Admin.')),
              );
            },
            child: const Text('Send to Admin'),
          ),
        ],
      ),
    );
  }
}
