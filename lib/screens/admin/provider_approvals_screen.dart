import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/provider_profile.dart';
import '../../services/app_state.dart';
import '../../widgets/common_widgets.dart';

/// Admin verifies CNIC/documents and approves or rejects providers.
/// Approved providers get the Verified badge and appear in search.
class ProviderApprovalsScreen extends StatelessWidget {
  const ProviderApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final pending = state.providers
        .where((p) => p.approvalStatus == ApprovalStatus.pending)
        .toList();
    final approved = state.providers
        .where((p) => p.approvalStatus == ApprovalStatus.approved)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Provider Approvals')),
      body: ListView(
        children: [
          const DemoModeBanner(),
          const SectionTitle('Pending approval'),
          if (pending.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('No pending providers.'),
            )
          else
            for (final provider in pending)
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${state.serviceById(provider.serviceId)?.name ?? provider.serviceId}'
                        ' - ${provider.area} - '
                        '${provider.experienceYears} years experience',
                      ),
                      Text('Phone: ${provider.phone}'),
                      Text('CNIC: ${provider.cnic}'),
                      if (provider.shopName != null)
                        Text('Shop: ${provider.shopName}'),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.badge),
                        label: const Text('View CNIC Photo'),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'CNIC image loads from private Storage '
                                '(Admin only).',
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                              ),
                              onPressed: () => state.setApproval(
                                provider.uid,
                                ApprovalStatus.rejected,
                              ),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => state.setApproval(
                                provider.uid,
                                ApprovalStatus.approved,
                              ),
                              child: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          const SectionTitle('Approved providers'),
          for (final provider in approved)
            Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.handyman)),
                title: Text(provider.name),
                subtitle: Text(
                  '${state.serviceById(provider.serviceId)?.name ?? provider.serviceId}'
                  ' - ${provider.area} - '
                  '${provider.ratingAvg.toStringAsFixed(1)} stars - '
                  '${provider.totalJobs} jobs'
                  '${provider.isBlocked ? ' - BLOCKED' : ''}',
                ),
                trailing: TextButton(
                  onPressed: () => state.setProviderBlocked(
                    provider.uid,
                    !provider.isBlocked,
                  ),
                  child: Text(provider.isBlocked ? 'Unblock' : 'Block'),
                ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
