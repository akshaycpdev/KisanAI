import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_locale.dart';
import 'screens/splash/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait — the Stitch designs are all portrait-only.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Load the saved language preference before the first frame so the
  // app never flickers between languages on startup.
  final localeController = AppLocaleController();
  await localeController.load();

  runApp(KisanAIApp(localeController: localeController));
}

class KisanAIApp extends StatelessWidget {
  final AppLocaleController localeController;
  const KisanAIApp({super.key, required this.localeController});

  @override
  Widget build(BuildContext context) {
    return AppLocaleScope(
      controller: localeController,
      child: MaterialApp(
        title: 'KISANAI',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const SplashScreen(),
      ),
    );
  }
}
