import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/complaint.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Admin complaint handling: read, reply, mark resolved.
/// Repeated complaints are the basis for warning/blocking a provider.
class ComplaintsScreen extends StatelessWidget {
  const ComplaintsScreen({super.key});

  void _resolveDialog(BuildContext context, String complaintId) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Resolve complaint'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Reply to customer',
            hintText: 'e.g. Provider has been warned.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<AppState>().resolveComplaint(
                complaintId,
                controller.text.trim(),
              );
              Navigator.of(dialogContext).pop();
            },
            child: const Text('Mark Resolved'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final dateFormat = DateFormat('d MMM yyyy');

    return Scaffold(
      appBar: AppBar(title: const Text('Complaints')),
      body: ListView(
        children: [
          const DemoModeBanner(),
          const SizedBox(height: 10),
          if (state.complaints.isEmpty)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('No complaints.'),
            ),
          for (final complaint in state.complaints)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            complaint.reason,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(
                            complaint.status == ComplaintStatus.open
                                ? 'Open'
                                : 'Resolved',
                          ),
                          backgroundColor:
                              complaint.status == ComplaintStatus.open
                              ? const Color(0xFFFEE2E2)
                              : const Color(0xFFDCFCE7),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${complaint.userName} about ${complaint.providerName}'
                      '${complaint.createdAt == null ? '' : ' - ${dateFormat.format(complaint.createdAt!)}'}',
                      style: TextStyle(color: Colors.grey.shade700),
                    ),
                    if (complaint.description.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(complaint.description),
                    ],
                    if (complaint.adminReply.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Admin reply: ${complaint.adminReply}',
                        style: const TextStyle(fontStyle: FontStyle.italic),
                      ),
                    ],
                    if (complaint.status == ComplaintStatus.open) ...[
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () => _resolveDialog(context, complaint.id),
                        child: const Text('Reply and Resolve'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
