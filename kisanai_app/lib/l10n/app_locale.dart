import 'package:flutter/material.dart';

import '../services/language_service.dart';
import 'crop_translations.dart';
import 'translations.dart';

/// Holds the app's currently selected language and notifies listeners
/// (which, via [AppLocaleScope], means the whole widget tree) whenever
/// it changes, so switching language updates every screen instantly.
class AppLocaleController extends ChangeNotifier {
  String _code = LanguageService.defaultCode;

  String get code => _code;

  Future<void> load() async {
    _code = await LanguageService.getLanguageCode();
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    if (_code == code) return;
    _code = code;
    await LanguageService.saveLanguageCode(code);
    notifyListeners();
  }

  /// Look up [key] in the current language, falling back to English (and
  /// finally to the key itself) if a translation hasn't been added yet.
  String translate(String key) {
    final currentMap = AppTranslations.data[_code];
    final value = currentMap?[key];
    if (value != null) return value;
    return AppTranslations.data['en']?[key] ?? key;
  }

  /// Look up an agricultural DISPLAY term (crop/disease/soil name).
  ///
  /// [englishTerm] must stay the value actually sent to the backend —
  /// this only swaps what's shown on screen. Falls back to [englishTerm]
  /// itself when no translation exists yet, so it's always safe to call.
  String translateTerm(String englishTerm) {
    return AppTermTranslations.terms[_code]?[englishTerm] ?? englishTerm;
  }
}

/// Makes the nearest [AppLocaleController] available to the widget tree and
/// rebuilds descendants that read it whenever the language changes.
class AppLocaleScope extends InheritedNotifier<AppLocaleController> {
  const AppLocaleScope({
    super.key,
    required AppLocaleController controller,
    required super.child,
  }) : super(notifier: controller);

  static AppLocaleController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppLocaleScope>();
    assert(scope != null, 'AppLocaleScope not found in context. Wrap the app root with it.');
    return scope!.notifier!;
  }
}

/// Usage: `context.tr('nav_home')` for UI strings, `context.trTerm('Rice')`
/// for agricultural terms (crop/disease/soil names) that must keep their
/// English value when sent to the backend.
extension AppLocaleTranslationX on BuildContext {
  String tr(String key) => AppLocaleScope.of(this).translate(key);
  String trTerm(String englishTerm) => AppLocaleScope.of(this).translateTerm(englishTerm);
}
