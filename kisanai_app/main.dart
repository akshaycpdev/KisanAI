import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'l10n/app_locale.dart';
import 'screens/splash/splash_screen.dart';
import 'theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env (OPENWEATHER_API_KEY etc.) before anything reads dotenv.env —
  // without this, the first read throws a NotInitializedError. The file is
  // gitignored (it holds API keys), so it won't exist on a fresh clone
  // until you create it locally. Don't let a missing file crash the whole
  // app on startup — WeatherService already checks dotenv.isInitialized
  // and shows a clear in-app message instead.
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    debugPrint(
      '[main] Could not load .env ($e). Create a .env file at the project '
      'root with OPENWEATHER_API_KEY=... — weather will show an error '
      'until then, but the rest of the app still works.',
    );
  }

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
