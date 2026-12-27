import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var supabaseReady = false;
  String? supabaseError;
  if (!SupabaseConfig.isConfigured) {
    supabaseError = 'Supabase is not configured yet.';
  } else {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.publishableKey,
      );
      supabaseReady = true;
    } catch (error) {
      supabaseError = 'Could not connect to live sync yet. Pull to retry.';
      debugPrint('Supabase init error: $error');
    }
  }

  runApp(
    OrangeCatNotesApp(
      supabaseReady: supabaseReady,
      supabaseError: supabaseError,
    ),
  );
}

class OrangeCatNotesApp extends StatelessWidget {
  const OrangeCatNotesApp({
    super.key,
    required this.supabaseReady,
    this.supabaseError,
  });

  final bool supabaseReady;
  final String? supabaseError;

  static const Color creamBackground = Color(0xFFFFF6EC);
  static const Color tangerineAccent = Color(0xFFFF8C42);
  static const Color warmEspresso = Color(0xFF4A2C1D);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: tangerineAccent,
      primary: tangerineAccent,
      surface: creamBackground,
      onSurface: warmEspresso,
    );

    return MaterialApp(
      title: 'Orange Cat Notes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: creamBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: creamBackground,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
        ),
        chipTheme: ChipThemeData(
          backgroundColor: Colors.white,
          selectedColor: const Color(0xFFFFE5CC),
          labelStyle: const TextStyle(color: warmEspresso),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      home: HomeScreen(
        supabaseReady: supabaseReady,
        supabaseError: supabaseError,
      ),
    );
  }
}
