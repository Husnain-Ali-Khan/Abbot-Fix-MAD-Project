import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/provider_profile.dart';
import '../../services/app_state.dart';
import '../../widgets/session_menu.dart';
import 'provider_dashboard_screen.dart';

/// Shown after provider registration until Admin approves.
/// Approval normally takes 1-2 working days. Before approval the
/// provider does not appear in customer search.
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final me = state.myProviderProfileOrNull;
    final approved = me?.approvalStatus == ApprovalStatus.approved;
    final rejected = me?.approvalStatus == ApprovalStatus.rejected;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Approval Pending'),
        actions: const [SessionMenuButton()],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            Icon(
              approved
                  ? Icons.verified
                  : rejected
                      ? Icons.cancel
                      : Icons.hourglass_top,
              size: 80,
              color: approved
                  ? const Color(0xFF16A34A)
                  : rejected
                      ? Colors.red
                      : const Color(0xFFF59E0B),
            ),
            const SizedBox(height: 20),
            Text(
              approved
                  ? 'You are approved, ${me?.name ?? ''}'
                  : rejected
                      ? 'Your profile was rejected'
                      : 'Your profile is sent for approval',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              approved
                  ? 'Admin approved your profile. Open your dashboard '
                      'and turn on the Availability switch to receive requests.'
                  : rejected
                      ? 'Admin rejected this profile. Please check your '
                          'CNIC/documents and register again.'
                      : 'Admin will verify your CNIC and documents. '
                          'Approval normally takes 1 to 2 working days. '
                          'Your profile is already in the Admin approval '
                          'queue. On this phone, use Switch role (top '
                          'right) -> As Admin to approve it for the demo.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.black54),
            ),
            const Spacer(),
            if (approved)
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute(
                    builder: (_) => const ProviderDashboardScreen(),
                  ),
                ),
                child: const Text('Open Provider Dashboard'),
              ),
          ],
        ),
      ),
    );
  }
}
