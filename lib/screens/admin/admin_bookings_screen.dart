import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Full bookings record for Admin, filterable by status.
class AdminBookingsScreen extends StatefulWidget {
  const AdminBookingsScreen({super.key});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  BookingStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    var bookings = state.bookings;
    if (_filter != null) {
      bookings = bookings.where((b) => b.status == _filter).toList();
    }
    final dateFormat = DateFormat('d MMM, h:mm a');

    return Scaffold(
      appBar: AppBar(title: const Text('All Bookings')),
      body: Column(
        children: [
          const DemoModeBanner(),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filter == null,
                  onSelected: (_) => setState(() => _filter = null),
                ),
                const SizedBox(width: 8),
                for (final status in BookingStatus.values) ...[
                  ChoiceChip(
                    label: Text(status.label),
                    selected: _filter == status,
                    onSelected: (_) => setState(() => _filter = status),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: bookings.isEmpty
                ? const Center(child: Text('No bookings in this status.'))
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: bookings.length,
                    itemBuilder: (context, index) {
                      final booking = bookings[index];
                      final service =
                          state.serviceById(booking.serviceId)?.name ??
                          booking.serviceId;
                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 5,
                        ),
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.receipt_long),
                          ),
                          title: Text(
                            '$service: ${booking.userName} -> '
                            '${booking.providerName}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${booking.status.label} - '
                            'Visit ${formatRupees(booking.visitingCharges)}'
                            '${booking.amountPaid != null ? ' - Paid ${formatRupees(booking.amountPaid!)}' : ''}\n'
                            '${booking.createdAt == null ? '' : dateFormat.format(booking.createdAt!)}',
                          ),
                          isThreeLine: true,
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
