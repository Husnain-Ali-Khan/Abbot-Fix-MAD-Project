import 'package:flutter/material.dart';

import 'provider_dashboard_screen.dart';

/// Shown after provider registration until Admin approves.
/// Approval normally takes 1-2 working days. Before approval the
/// provider does not appear in customer search.
class PendingApprovalScreen extends StatelessWidget {
  const PendingApprovalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Approval Pending')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Spacer(),
            const Icon(Icons.hourglass_top, size: 80, color: Color(0xFFF59E0B)),
            const SizedBox(height: 20),
            const Text(
              'Your profile is sent for approval',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              'Admin will verify your CNIC and documents. '
              'Approval normally takes 1 to 2 working days. '
              'After approval you will appear in customer searches '
              'with a Verified badge and can turn on Available Now.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
            const Spacer(),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const ProviderDashboardScreen(),
                ),
              ),
              child: const Text('Demo: Open Provider Dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}
