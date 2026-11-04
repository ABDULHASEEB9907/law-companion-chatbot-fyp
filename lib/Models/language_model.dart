class AppLanguage {
  final String code; // Language code for translation (e.g., 'en', 'ur', 'ar')
  final String speechCode; // BCP-47 language tag for Speech-to-Text (e.g., 'en-US', 'ur-PK', 'ar-SA')
  final String name; // Display name in English
  final String nativeName; // Native script name
  final bool isRtl; // Right-to-left text direction
  final String hintText; // Localized placeholder for input field

  const AppLanguage({
    required this.code,
    required this.speechCode,
    required this.name,
    required this.nativeName,
    required this.isRtl,
    required this.hintText,
  });

  static const List<AppLanguage> supportedLanguages = [
    AppLanguage(
      code: 'en',
      speechCode: 'en-US',
      name: 'English',
      nativeName: 'English',
      isRtl: false,
      hintText: 'Ask a legal question...',
    ),
    AppLanguage(
      code: 'ur',
      speechCode: 'ur-PK',
      name: 'Urdu',
      nativeName: 'اردو',
      isRtl: true,
      hintText: 'اپنا قانونی سوال یہاں لکھیں...',
    ),
    AppLanguage(
      code: 'ar',
      speechCode: 'ar-SA',
      name: 'Arabic',
      nativeName: 'العربية',
      isRtl: true,
      hintText: 'اكتب استفسارك القانوني هنا...',
    ),
  ];

  static AppLanguage defaultLanguage() => supportedLanguages[0];

  static AppLanguage findByCode(String code) {
    return supportedLanguages.firstWhere(
      (lang) => lang.code.toLowerCase() == code.toLowerCase(),
      orElse: () => defaultLanguage(),
    );
  }

  static AppLanguage findByName(String name) {
    return supportedLanguages.firstWhere(
      (lang) =>
          lang.name.toLowerCase() == name.toLowerCase() ||
          lang.nativeName == name,
      orElse: () => defaultLanguage(),
    );
  }
}
