import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'l10n/app_locale.dart';
import 'theme/app_theme.dart';

import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(const KISANAIApp());
}

/// Languages in our list that are written right-to-left.
const _rtlLanguageCodes = {'ur', 'ks', 'sd'};

class KISANAIApp extends StatefulWidget {
  const KISANAIApp({super.key});

  @override
  State<KISANAIApp> createState() => _KISANAIAppState();
}

class _KISANAIAppState extends State<KISANAIApp> {
  final AppLocaleController _localeController = AppLocaleController();

  @override
  void initState() {
    super.initState();
    _localeController.load();
  }

  @override
  void dispose() {
    _localeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppLocaleScope(
      controller: _localeController,
      child: AnimatedBuilder(
        animation: _localeController,
        builder: (context, _) {
          final isRtl = _rtlLanguageCodes.contains(_localeController.code);
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: "KISANAI",

            theme: AppTheme.lightTheme,

            // SplashScreen should navigate to MainNavigationScreen when it's
            // done (see note below) — this file itself doesn't change further.
            home: const SplashScreen(),
            builder: (context, child) {
              return Directionality(
                textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
                child: child ?? const SizedBox.shrink(),
              );
            },
          );
        },
      ),
    );
  }
}

