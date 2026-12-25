import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme.dart';
import '../../services/app_state.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../widgets/loading_overlay.dart';
import '../../widgets/session_menu.dart';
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
    final state = context.read<AppState>();
    await state.restore();
    if (!mounted) return;

    Widget next = const PhoneLoginScreen();
    if (state.isDemoMode) {
      // Saved demo session: straight to the role home, no OTP again.
      if (state.isLoggedIn) next = homeForRole(state);
    } else {
      // Live Firebase: Firebase Auth keeps the session on the phone.
      // The role (including admin) comes from the Firestore user
      // document, so an admin whose role was set in the console
      // lands in the Admin Panel without any demo shortcut.
      final authUser = AuthService.instance.currentUser;
      if (authUser != null) {
        try {
          final doc = await FirestoreService.instance.getUser(authUser.uid);
          if (doc != null) {
            state.setSession(
              name: doc.name,
              phoneNumber: doc.phone,
              userRole: doc.role,
              uid: doc.uid,
              providerId: doc.role == UserRole.provider ? doc.uid : null,
            );
            if (doc.role == UserRole.provider) {
              final profile =
                  await FirestoreService.instance.getProvider(doc.uid);
              if (profile != null) {
                state.upsertProvider(profile, makeMine: true);
              }
            }
            next = homeForRole(state);
          } else if (state.isLoggedIn && state.userId == authUser.uid) {
            next = homeForRole(state);
          }
        } catch (_) {
          if (state.isLoggedIn && state.userId == authUser.uid) {
            next = homeForRole(state);
          }
        }
      }
    }
    if (!mounted) return;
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
