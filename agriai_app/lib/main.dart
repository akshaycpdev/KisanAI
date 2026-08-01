import 'package:flutter/material.dart';

import 'theme/app_theme.dart';

import 'screens/splash/splash_screen.dart';

void main() {
  runApp(const AgriAIApp());
}

class AgriAIApp extends StatelessWidget {
  const AgriAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "AgriAI",

      theme: AppTheme.lightTheme,

      home: const SplashScreen(),
    );
  }
}