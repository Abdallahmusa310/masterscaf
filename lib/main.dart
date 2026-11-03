import 'dart:ui';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masterscaf/core/app/masterscaff_app.dart';
import 'package:masterscaf/core/config/config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _setupErrorHandling();

  // Show a screen instead of a blank page if the keys were not passed.
  if (AppConfig.supabaseUrl.isEmpty || AppConfig.supabaseAnonKey.isEmpty) {
    runApp(
      const _StartupErrorApp(
        message: kDebugMode
            ? 'Missing SUPABASE_URL / SUPABASE_ANON_KEY.\n'
                  'Run with --dart-define=SUPABASE_URL=... '
                  '--dart-define=SUPABASE_ANON_KEY=...'
            : 'The app is not configured correctly. Please contact support.',
      ),
    );
    return;
  }

  try {
    // Independent of each other, so they start together.
    await Future.wait<void>([
      EasyLocalization.ensureInitialized(),
      Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      ),
    ]);
  } catch (e, st) {
    debugPrint('Startup failed: $e\n$st');
    runApp(
      const _StartupErrorApp(
        message: 'Could not start the app. Please try again.',
      ),
    );
    return;
  }

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      path: 'assets/translation',
      fallbackLocale: const Locale('en'),
      // Used only on the very first run; after that the saved choice wins.
      startLocale: const Locale('en'),
      child: const ProviderScope(child: MasterscaffApp()),
    ),
  );
}

void _setupErrorHandling() {
  // Errors thrown inside the Flutter framework (build, layout, paint).
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    // Hook point: send `details` to crash reporting here later.
  };

  // Uncaught async errors (futures, streams, platform channels).
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true;
  };

  // In release, a broken widget shows a small icon instead of the gray box.
  // In debug the normal red error screen stays so you can see the problem.
  if (kReleaseMode) {
    ErrorWidget.builder = (details) =>
        const Center(child: Icon(Icons.error_outline, color: Colors.grey));
  }
}

class _StartupErrorApp extends StatelessWidget {
  const _StartupErrorApp({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(message, textAlign: TextAlign.center),
          ),
        ),
      ),
    );
  }
}
