import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/learning/models.dart';

/// Languages supported by the app (plan section 10).
const supportedAppLocales = <Locale>[
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans', countryCode: 'CN'),
  Locale('en'),
  Locale('ja'),
  Locale('ko'),
];

/// Native names shown in the language picker.
String localeDisplayName(Locale locale) => switch (locale.toLanguageTag()) {
  'zh-Hant-TW' => '繁體中文',
  'zh-Hans-CN' => '简体中文',
  'en' => 'English',
  'ja' => '日本語',
  'ko' => '한국어',
  _ => locale.toLanguageTag(),
};

/// Holds user-chosen theme mode and language, persisted on the device.
/// A null [locale] means "follow the phone's language".
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    _themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == _prefs.getString(_themeKey),
      orElse: () => ThemeMode.system,
    );
    final tag = _prefs.getString(_localeKey);
    _locale = supportedAppLocales
        .where((l) => l.toLanguageTag() == tag)
        .firstOrNull;
    // The youngest stage is the safe default for age-appropriate answers.
    _learnerStage = CourseLevel.values.firstWhere(
      (s) => s.name == _prefs.getString(_stageKey),
      orElse: () => CourseLevel.elementary,
    );
  }

  static const _themeKey = 'settings.themeMode';
  static const _localeKey = 'settings.locale';
  static const _stageKey = 'settings.learnerStage';

  final SharedPreferences _prefs;
  late ThemeMode _themeMode;
  Locale? _locale;
  late CourseLevel _learnerStage;

  ThemeMode get themeMode => _themeMode;
  Locale? get locale => _locale;

  /// Used to pitch AI tutor answers at the right age.
  CourseLevel get learnerStage => _learnerStage;

  Future<void> setLearnerStage(CourseLevel stage) async {
    if (stage == _learnerStage) return;
    _learnerStage = stage;
    notifyListeners();
    await _prefs.setString(_stageKey, stage.name);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setString(_themeKey, mode.name);
  }

  Future<void> setLocale(Locale? locale) async {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    if (locale == null) {
      await _prefs.remove(_localeKey);
    } else {
      await _prefs.setString(_localeKey, locale.toLanguageTag());
    }
  }
}

/// Picks the best supported locale for the device language, so that
/// zh-TW / zh-HK map to Traditional and zh-CN / zh-SG to Simplified.
Locale resolveAppLocale(Locale? device) {
  if (device == null) return supportedAppLocales.first;
  if (device.languageCode == 'zh') {
    final simplified =
        device.scriptCode == 'Hans' ||
        (device.scriptCode == null &&
            const {'CN', 'SG'}.contains(device.countryCode));
    return simplified ? supportedAppLocales[1] : supportedAppLocales[0];
  }
  return supportedAppLocales.firstWhere(
    (l) => l.languageCode == device.languageCode,
    orElse: () => supportedAppLocales.first,
  );
}
