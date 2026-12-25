import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Tries to start Firebase. If the project is not configured yet
/// (no google-services.json / GoogleService-Info.plist /
/// firebase_options.dart), the app still runs in DEMO MODE with
/// sample data instead of crashing.
///
/// To go live, the project owner must:
///   1. Create a Firebase project in the Firebase Console.
///   2. Run: dart pub global activate flutterfire_cli
///      then: flutterfire configure
///   3. Enable Phone Authentication, Firestore, Storage and FCM.
/// See README.md for the full checklist.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _ready = false;

  /// True when Firebase initialised successfully.
  static bool get isReady => _ready;

  /// True when running on sample data (Firebase not configured).
  static bool get isDemoMode => !_ready;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp();
      _ready = true;
      debugPrint('AbbotFix: Firebase ready.');
    } catch (e) {
      _ready = false;
      debugPrint(
        'AbbotFix: Firebase not configured yet, running in DEMO MODE. ($e)',
      );
    }
  }
}
