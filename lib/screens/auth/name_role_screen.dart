import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../models/app_user.dart';
import '../../services/app_state.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../widgets/session_menu.dart';
import '../provider/provider_registration_screen.dart';
import '../user/user_home_screen.dart';

/// After OTP: write name and choose role.
/// Customer needs nothing else (no photo, no area - locked flow).
/// Provider continues to the registration form (CNIC, category, shop).
class NameRoleScreen extends StatefulWidget {
  const NameRoleScreen({super.key, required this.phone});

  final String phone;

  @override
  State<NameRoleScreen> createState() => _NameRoleScreenState();
}

class _NameRoleScreenState extends State<NameRoleScreen> {
  final _nameController = TextEditingController();
  UserRole _role = UserRole.user;
  String? _error;

  Future<void> _continue() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please write your name.');
      return;
    }
    final state = context.read<AppState>();
    // Admin allowlist wins over the role cards (live mode only;
    // the list is empty until the owner adds his number).
    final role =
        (!state.isDemoMode && AuthService.instance.isAdminPhone(widget.phone))
            ? UserRole.admin
            : _role;
    final uid = AuthService.instance.currentUser?.uid;
    state.setSession(
      name: name,
      phoneNumber: widget.phone,
      userRole: role,
      uid: uid,
    );
    // Save the user document so the next OTP login (and the splash
    // screen) can route by role without asking name/role again.
    // Firestore rules do not let a user create themselves as admin,
    // so an allowlisted admin still needs role='admin' set in the
    // console once — see FIXES-v3.md. Failure here must not block
    // entering the app.
    try {
      await FirestoreService.instance.saveUser(
        AppUser(
          uid: state.userId,
          name: name,
          phone: widget.phone,
          role: role,
          createdAt: DateTime.now(),
        ),
      );
    } catch (_) {}
    if (!mounted) return;
    final Widget next = switch (role) {
      UserRole.admin => homeForRole(state),
      UserRole.user => const UserHomeScreen(),
      // Returning provider with a saved profile skips registration.
      UserRole.provider => state.myProviderProfileOrNull == null
          ? const ProviderRegistrationScreen()
          : homeForRole(state),
    };
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => next),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Your name')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 28),
            const Text(
              'I am here to:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.search,
              title: 'Find a service',
              subtitle: 'Barber, plumber, electrician and more near me',
              selected: _role == UserRole.user,
              onTap: () => setState(() => _role = UserRole.user),
            ),
            const SizedBox(height: 12),
            _RoleCard(
              icon: Icons.handyman,
              title: 'Provide a service',
              subtitle: 'Register as a karigar and receive booking requests',
              selected: _role == UserRole.provider,
              onTap: () => setState(() => _role = UserRole.provider),
            ),
            const Spacer(),
            ElevatedButton(onPressed: _continue, child: const Text('Continue')),
          ],
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? const Color(0xFF0E7C5B) : Colors.transparent,
          width: 2,
        ),
      ),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF0E7C5B), size: 30),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: selected
            ? const Icon(Icons.check_circle, color: Color(0xFF0E7C5B))
            : const Icon(Icons.circle_outlined, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
