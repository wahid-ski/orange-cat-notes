import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  var firebaseReady = false;
  String? firebaseError;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (error) {
    firebaseError =
        'Waiting for Firebase config (google-services.json) to sync between phones.';
    debugPrint('Firebase init error: $error');
  }

  runApp(
    OrangeCatNotesApp(
      firebaseReady: firebaseReady,
      firebaseError: firebaseError,
    ),
  );
}

class OrangeCatNotesApp extends StatelessWidget {
  const OrangeCatNotesApp({
    super.key,
    required this.firebaseReady,
    this.firebaseError,
  });

  final bool firebaseReady;
  final String? firebaseError;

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
        firebaseReady: firebaseReady,
        firebaseError: firebaseError,
      ),
    );
  }
}
