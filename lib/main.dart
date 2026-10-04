import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:masterscaf/core/config/config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:masterscaf/core/app/masterscaff_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fails early with a clear message if the keys were not passed.
  if (AppConfig.supabaseUrl.isEmpty || AppConfig.supabaseAnonKey.isEmpty) {
    throw StateError(
      'Missing SUPABASE_URL / SUPABASE_ANON_KEY. '
      'Run with --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...',
    );
  }

  await Supabase.initialize(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: MasterscaffApp()));
}
