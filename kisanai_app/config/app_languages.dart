/// A single selectable app language.
class AppLanguage {
  final String code; // ISO 639-1 / 639-2 code, used as the stored value
  final String englishName;
  final String nativeName;

  const AppLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
  });
}

/// English + all 22 languages listed in the 8th Schedule of the
/// Indian Constitution, so farmers can use KISANAI in their own language.
class AppLanguages {
  AppLanguages._();

  static const List<AppLanguage> all = [
    AppLanguage(code: 'en', englishName: 'English', nativeName: 'English'),
    AppLanguage(code: 'as', englishName: 'Assamese', nativeName: 'অসমীয়া'),
    AppLanguage(code: 'bn', englishName: 'Bengali', nativeName: 'বাংলা'),
    AppLanguage(code: 'brx', englishName: 'Bodo', nativeName: 'बड़ो'),
    AppLanguage(code: 'doi', englishName: 'Dogri', nativeName: 'डोगरी'),
    AppLanguage(code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી'),
    AppLanguage(code: 'hi', englishName: 'Hindi', nativeName: 'हिन्दी'),
    AppLanguage(code: 'kn', englishName: 'Kannada', nativeName: 'ಕನ್ನಡ'),
    AppLanguage(code: 'ks', englishName: 'Kashmiri', nativeName: 'کٲشُر'),
    AppLanguage(code: 'kok', englishName: 'Konkani', nativeName: 'कोंकणी'),
    AppLanguage(code: 'mai', englishName: 'Maithili', nativeName: 'मैथिली'),
    AppLanguage(code: 'ml', englishName: 'Malayalam', nativeName: 'മലയാളം'),
    AppLanguage(code: 'mni', englishName: 'Manipuri (Meitei)', nativeName: 'ꯃꯩꯇꯩꯂꯣꯟ'),
    AppLanguage(code: 'mr', englishName: 'Marathi', nativeName: 'मराठी'),
    AppLanguage(code: 'ne', englishName: 'Nepali', nativeName: 'नेपाली'),
    AppLanguage(code: 'or', englishName: 'Odia', nativeName: 'ଓଡ଼ିଆ'),
    AppLanguage(code: 'pa', englishName: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ'),
    AppLanguage(code: 'sa', englishName: 'Sanskrit', nativeName: 'संस्कृतम्'),
    AppLanguage(code: 'sat', englishName: 'Santali', nativeName: 'ᱥᱟᱱᱛᱟᱲᱤ'),
    AppLanguage(code: 'sd', englishName: 'Sindhi', nativeName: 'سنڌي'),
    AppLanguage(code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்'),
    AppLanguage(code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు'),
    AppLanguage(code: 'ur', englishName: 'Urdu', nativeName: 'اردو'),
  ];

  static AppLanguage byCode(String code) {
    return all.firstWhere((l) => l.code == code, orElse: () => all.first);
  }
}
