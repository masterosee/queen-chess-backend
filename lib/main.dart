import 'package:flutter/material.dart';
import 'screens/lobby_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Jeu d\'Échecs',
      theme: ThemeData(
        primarySwatch: Colors.brown,
      ),
      home: const LobbyScreen(),
    );
  }
}
