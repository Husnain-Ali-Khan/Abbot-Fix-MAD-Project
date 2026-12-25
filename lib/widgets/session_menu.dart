import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants.dart';
import '../models/provider_profile.dart';
import '../screens/admin/admin_dashboard_screen.dart';
import '../screens/auth/phone_login_screen.dart';
import '../screens/provider/pending_approval_screen.dart';
import '../screens/provider/provider_dashboard_screen.dart';
import '../screens/user/user_home_screen.dart';
import '../services/app_state.dart';
import '../services/auth_service.dart';

/// Home screen for the current session role. A provider whose
/// profile is still pending approval lands on the pending screen.
Widget homeForRole(AppState state) {
  return switch (state.role) {
    UserRole.user => const UserHomeScreen(),
    UserRole.admin => const AdminDashboardScreen(),
    UserRole.provider =>
      state.myProviderProfileOrNull?.approvalStatus == ApprovalStatus.approved
          ? const ProviderDashboardScreen()
          : const PendingApprovalScreen(),
  };
}

void goHomeForRole(BuildContext context) {
  final state = context.read<AppState>();
  Navigator.of(context).pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => homeForRole(state)),
    (route) => false,
  );
}

/// AppBar menu available in every mode: switch role (single-phone
/// demo flow) and logout. Without this there was no way out of a
/// mode and no way to test customer -> provider -> admin on one
/// phone.
class SessionMenuButton extends StatelessWidget {
  const SessionMenuButton({super.key});

  Future<void> _logout(BuildContext context) async {
    final state = context.read<AppState>();
    state.logout();
    await AuthService.instance.signOut();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const PhoneLoginScreen()),
      (route) => false,
    );
  }

  Future<void> _switchRole(BuildContext context) async {
    final state = context.read<AppState>();
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) {
        final sheetState = sheetContext.watch<AppState>();
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(
                title: Text(
                  'Switch role',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'One phone can test the full flow: customer sends '
                  'request, provider accepts, admin sees revenue.',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.search),
                title: const Text('As Customer'),
                subtitle: Text(
                  sheetState.role == UserRole.user
                      ? 'Current: ${sheetState.userName}'
                      : 'Back to the customer who sent the request',
                ),
                onTap: () => Navigator.of(sheetContext).pop('customer'),
              ),
              const Divider(height: 1),
              for (final provider in sheetState.providers)
                ListTile(
                  leading: const Icon(Icons.handyman),
                  title: Text('As Provider: ${provider.name}'),
                  subtitle: Text(
                    '${sheetState.serviceById(provider.serviceId)?.name ?? provider.serviceId}'
                    ' - ${provider.approvalStatus.label}'
                    '${sheetState.pendingRequestFor(provider.uid) != null ? ' - HAS A WAITING REQUEST' : ''}',
                  ),
                  onTap: () => Navigator.of(sheetContext)
                      .pop('provider:${provider.uid}'),
                ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.admin_panel_settings),
                title: const Text('As Admin'),
                subtitle: const Text(
                  'Approvals, bookings, complaints, revenue',
                ),
                onTap: () => Navigator.of(sheetContext).pop('admin'),
              ),
            ],
          ),
        );
      },
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'customer') {
      state.switchToCustomer();
    } else if (choice == 'admin') {
      state.switchToAdmin();
    } else if (choice.startsWith('provider:')) {
      final provider = state.providerById(choice.substring(9));
      if (provider == null) return;
      state.switchToProvider(provider);
    }
    if (!context.mounted) return;
    goHomeForRole(context);
  }

  Future<void> _resetDemo(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset demo data?'),
        content: const Text(
          'Bookings, chat and registered providers on this phone '
          'will go back to the original sample data. Your login '
          'stays.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    context.read<AppState>().resetDemoData();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Demo data reset.')));
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.account_circle),
      tooltip: 'Account',
      onSelected: (value) {
        if (value == 'switch') _switchRole(context);
        if (value == 'logout') _logout(context);
        if (value == 'reset') _resetDemo(context);
      },
      itemBuilder: (context) => const [
        PopupMenuItem(
          value: 'switch',
          child: ListTile(
            leading: Icon(Icons.swap_horiz),
            title: Text('Switch role'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'reset',
          child: ListTile(
            leading: Icon(Icons.restart_alt),
            title: Text('Reset demo data'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
        PopupMenuItem(
          value: 'logout',
          child: ListTile(
            leading: Icon(Icons.logout),
            title: Text('Logout'),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}
