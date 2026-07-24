import 'package:flutter/material.dart';
import 'screens/auth/login_screen.dart';
import 'screens/navigation/bottom_nav_screen.dart';

void main() {
  runApp(const AgriAIApp());
}

class AgriAIApp extends StatelessWidget {
  const AgriAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AgriAI',
      theme: ThemeData(
        primarySwatch: Colors.green,
        scaffoldBackgroundColor: Colors.white,
      ),
      home: const BottomNavScreen(),
    );
  }
}