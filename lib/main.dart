import 'package:flutter/material.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(const MyApp());
}

// ✅ FIX DÉFINITIF : Custom ScrollBehavior pour éliminer l'effet glow gris
class NoGlowScrollBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    // Retourne juste l'enfant sans l'effet glow
    return child;
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Queen Chess',

      // ✅ FIX GLOW : Appliquer le ScrollBehavior personnalisé à TOUTE l'app
      scrollBehavior: NoGlowScrollBehavior(),

      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFF1a1a2e),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
          surface: const Color(0xFF1a1a2e),
        ),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}
