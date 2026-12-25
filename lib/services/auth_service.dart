import 'package:firebase_auth/firebase_auth.dart';

import '../core/constants.dart';
import '../core/utils.dart';
import 'firebase_bootstrap.dart';

/// Phone number + OTP login (inDrive style).
///
/// First time: enter number -> OTP SMS -> enter code -> logged in.
/// After that Firebase keeps the session saved on the phone, so the
/// app opens directly on the home screen. No daily login, no password.
///
/// In DEMO MODE (Firebase not configured) the fixed code 123456 works
/// so the full flow can be shown in viva without an SMS account.
class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  FirebaseAuth? get _auth =>
      FirebaseBootstrap.isReady ? FirebaseAuth.instance : null;

  String? _verificationId;
  String? _demoPhone;

  /// Emits the signed-in user, or null. The splash screen listens to
  /// this to decide: home screen or login screen.
  Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return Stream.value(null);
    return auth.authStateChanges();
  }

  User? get currentUser => _auth?.currentUser;

  /// True when this phone is on the admin allowlist
  /// (AppConstants.adminPhones). The other admin path is a Firestore
  /// users/{uid} document with role 'admin' — see FIXES-v3.md.
  bool isAdminPhone(String phone) =>
      AppConstants.adminPhones.contains(normalizePkPhone(phone));
  bool get isLoggedIn => currentUser != null || _demoPhone != null;
  String? get currentPhone => currentUser?.phoneNumber ?? _demoPhone;

  /// Step 1: send the OTP SMS.
  /// [onCodeSent] fires when the SMS is on its way.
  /// [onAutoVerified] fires on Android when the SMS is read automatically.
  Future<void> sendOtp({
    required String phone,
    required void Function() onCodeSent,
    required void Function(String error) onError,
    void Function()? onAutoVerified,
  }) async {
    final normalized = normalizePkPhone(phone);
    final auth = _auth;

    if (auth == null) {
      // Demo mode: pretend the SMS was sent. Code is always 123456.
      _demoPhone = normalized;
      await Future<void>.delayed(const Duration(milliseconds: 600));
      onCodeSent();
      return;
    }

    await auth.verifyPhoneNumber(
      phoneNumber: normalized,
      timeout: const Duration(seconds: 60),
      verificationCompleted: (credential) async {
        // Android auto-read the SMS code.
        await auth.signInWithCredential(credential);
        onAutoVerified?.call();
      },
      verificationFailed: (e) {
        onError(e.message ?? 'Phone verification failed.');
      },
      codeSent: (verificationId, resendToken) {
        _verificationId = verificationId;
        onCodeSent();
      },
      codeAutoRetrievalTimeout: (verificationId) {
        _verificationId = verificationId;
      },
    );
  }

  /// Step 2: check the code the user typed.
  /// Returns true on success, throws with a readable message on failure.
  Future<bool> verifyOtp(String smsCode) async {
    final auth = _auth;
    if (auth == null) {
      // Demo mode fixed code.
      if (smsCode.trim() == '123456') return true;
      throw Exception('Wrong code. In demo mode use 123456.');
    }
    final verificationId = _verificationId;
    if (verificationId == null) {
      throw Exception('Please request a new code first.');
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode.trim(),
    );
    await auth.signInWithCredential(credential);
    return true;
  }

  Future<void> signOut() async {
    _demoPhone = null;
    _verificationId = null;
    await _auth?.signOut();
  }
}
