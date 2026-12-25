import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/utils.dart';
import '../../services/app_state.dart';
import '../../services/auth_service.dart';
import '../admin/admin_dashboard_screen.dart';
import '../provider/provider_dashboard_screen.dart';
import '../user/user_home_screen.dart';
import 'otp_screen.dart';

/// Phone number login. OTP is asked only the first time;
/// afterwards Firebase keeps the session saved.
class PhoneLoginScreen extends StatefulWidget {
  const PhoneLoginScreen({super.key});

  @override
  State<PhoneLoginScreen> createState() => _PhoneLoginScreenState();
}

class _PhoneLoginScreenState extends State<PhoneLoginScreen> {
  final _phoneController = TextEditingController();
  bool _sending = false;
  String? _error;

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (!isValidPkPhone(phone)) {
      setState(() => _error = 'Enter a valid mobile number, e.g. 03001234567');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    await AuthService.instance.sendOtp(
      phone: phone,
      onCodeSent: () {
        if (!mounted) return;
        setState(() => _sending = false);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OtpScreen(phone: normalizePkPhone(phone)),
          ),
        );
      },
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _sending = false;
          _error = error;
        });
      },
      onAutoVerified: () {
        // Android read the SMS automatically.
        if (!mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                OtpScreen(phone: normalizePkPhone(phone), autoVerified: true),
          ),
        );
      },
    );
  }

  /// Demo shortcuts so the team/examiner can see every role quickly.
  void _demoEnter(UserRole role) {
    final state = context.read<AppState>();
    state.setSession(
      name: switch (role) {
        UserRole.user => 'Ali Khan',
        UserRole.provider => 'Ahmed Khan',
        UserRole.admin => 'Admin',
      },
      phoneNumber: '+923001234567',
      userRole: role,
      uid: switch (role) {
        UserRole.user => 'demo-user',
        UserRole.provider => 'demo-barber-1',
        UserRole.admin => 'demo-admin',
      },
      providerId: role == UserRole.provider ? 'demo-barber-1' : null,
    );
    final Widget next = switch (role) {
      UserRole.user => const UserHomeScreen(),
      UserRole.provider => const ProviderDashboardScreen(),
      UserRole.admin => const AdminDashboardScreen(),
    };
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => next));
  }

  @override
  Widget build(BuildContext context) {
    final isDemo = context.watch<AppState>().isDemoMode;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),
              const Icon(Icons.handyman, size: 64, color: Color(0xFF0E7C5B)),
              const SizedBox(height: 16),
              const Text(
                'Welcome to AbbotFix',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Login with your mobile number. '
                'OTP is asked only the first time.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 36),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Mobile number',
                  hintText: '0300 1234567',
                  prefixIcon: Icon(Icons.phone),
                  prefixText: '+92 ',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _sending ? null : _sendOtp,
                child: _sending
                    ? const SizedBox(
                        height: 22,
                        width: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Send OTP Code'),
              ),
              const SizedBox(height: 12),
              const Text(
                'Admin? Login with your admin mobile number. '
                'After OTP the app checks your role and opens the '
                'Admin Panel.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontSize: 12),
              ),
              if (isDemo) ...[
                const SizedBox(height: 28),
                const Divider(),
                const Text(
                  'Demo mode - enter without OTP:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 12),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 10,
                  children: [
                    OutlinedButton(
                      onPressed: () => _demoEnter(UserRole.user),
                      child: const Text('As Customer'),
                    ),
                    OutlinedButton(
                      onPressed: () => _demoEnter(UserRole.provider),
                      child: const Text('As Provider'),
                    ),
                    OutlinedButton(
                      onPressed: () => _demoEnter(UserRole.admin),
                      child: const Text('As Admin'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
