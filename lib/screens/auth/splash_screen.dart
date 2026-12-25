import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../services/app_state.dart';
import '../../services/auth_service.dart';
import '../../widgets/loading_overlay.dart';
import '../admin/admin_dashboard_screen.dart';
import '../provider/provider_dashboard_screen.dart';
import '../user/user_home_screen.dart';
import 'phone_login_screen.dart';

/// First screen. Checks the saved session:
/// already logged in -> straight to the role's home screen
/// (no daily login), otherwise -> phone login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;
  String _status = 'Loading AbbotFix...';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.92, end: 1.08).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
    _decide();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _decide() async {
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => _status = 'Checking your login...');
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final state = context.read<AppState>();
    final loggedIn =
        AuthService.instance.isLoggedIn && state.userName.isNotEmpty;
    final Widget next = !loggedIn
        ? const PhoneLoginScreen()
        : switch (state.role) {
            UserRole.user => const UserHomeScreen(),
            UserRole.provider => const ProviderDashboardScreen(),
            UserRole.admin => const AdminDashboardScreen(),
          };
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.headerGradient),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _pulse,
                child: Container(
                  height: 108,
                  width: 108,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(28),
                  ),
                  child: const Icon(
                    Icons.handyman,
                    size: 56,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'AbbotFix',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Verified karigars of Abbottabad, available now',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70, fontSize: 15),
              ),
              const SizedBox(height: 40),
              AppLoadingIndicator(label: _status, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
