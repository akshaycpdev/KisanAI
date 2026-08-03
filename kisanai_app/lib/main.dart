import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'theme/app_theme.dart';

import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(const KISANAIApp());
}

class KISANAIApp extends StatelessWidget {
  const KISANAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: "KISANAI",

      theme: AppTheme.lightTheme,

      // SplashScreen should navigate to MainNavigationScreen when it's
      // done (see note below) — this file itself doesn't change further.
      home: const SplashScreen(),
    );
  }
}
