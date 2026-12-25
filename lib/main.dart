import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme.dart';
import 'screens/auth/splash_screen.dart';
import 'services/app_state.dart';
import 'services/firebase_bootstrap.dart';
import 'services/notification_service.dart';

/// AbbotFix entry point.
///
/// Firebase is initialised in a guarded way: if the project is not
/// configured yet, the app runs in DEMO MODE with sample data instead
/// of crashing. See README.md for the Firebase setup checklist.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseBootstrap.init();
  await NotificationService.instance.init();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState(),
      child: const AbbotFixApp(),
    ),
  );
}

class AbbotFixApp extends StatelessWidget {
  const AbbotFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AbbotFix',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const SplashScreen(),
    );
  }
}
