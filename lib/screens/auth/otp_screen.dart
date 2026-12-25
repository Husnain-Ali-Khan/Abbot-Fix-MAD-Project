import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../services/app_state.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_service.dart';
import '../../widgets/session_menu.dart';
import 'name_role_screen.dart';

/// 6-digit OTP entry. In demo mode the code is 123456.
class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.phone, this.autoVerified = false});

  final String phone;
  final bool autoVerified;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _codeController = TextEditingController();
  bool _verifying = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.autoVerified) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goNext());
    }
  }

  /// After OTP: a returning user (Firestore document exists) goes
  /// straight to their role home — including Admin, whose role is
  /// read from users/{uid}.role. An allowlisted admin phone also
  /// routes to Admin. Only a brand-new user sees name + role.
  Future<void> _goNext() async {
    final state = context.read<AppState>();
    if (!state.isDemoMode) {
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
            if (!mounted) return;
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => homeForRole(state)),
              (route) => false,
            );
            return;
          }
        } catch (_) {
          // Fall through to name + role; the document is created there.
        }
      }
      if (AuthService.instance.isAdminPhone(widget.phone)) {
        state.setSession(
          name: 'Admin',
          phoneNumber: widget.phone,
          userRole: UserRole.admin,
          uid: authUser?.uid,
        );
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => homeForRole(state)),
          (route) => false,
        );
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => NameRoleScreen(phone: widget.phone)),
    );
  }

  Future<void> _verify() async {
    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      await AuthService.instance.verifyOtp(_codeController.text);
      if (!mounted) return;
      await _goNext();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _verifying = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.watch<AppState>().isDemoMode;
    return Scaffold(
      appBar: AppBar(title: const Text('Verify OTP')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Code sent to ${widget.phone}',
              style: const TextStyle(fontSize: 16),
            ),
            if (isDemo) ...[
              const SizedBox(height: 8),
              const Text(
                'Demo mode: use code 123456',
                style: TextStyle(color: Color(0xFF92400E)),
              ),
            ],
            const SizedBox(height: 24),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, letterSpacing: 8),
              decoration: const InputDecoration(
                hintText: '------',
                counterText: '',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _verifying ? null : _verify,
              child: _verifying
                  ? const SizedBox(
                      height: 22,
                      width: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Verify and Continue'),
            ),
          ],
        ),
      ),
    );
  }
}
