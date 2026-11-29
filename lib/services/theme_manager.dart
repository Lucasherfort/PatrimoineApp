import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'settings_service.dart';

class ThemeManager with ChangeNotifier {
  static final ThemeManager _instance = ThemeManager._internal();
  factory ThemeManager() => _instance;
  ThemeManager._internal();

  final SettingsService _settingsService = SettingsService();
  AppThemeMode _themeMode = AppThemeMode.adaptive;
  Locale? _locale = const Locale('fr', 'FR');
  String _fontName = 'Default';
  final bool _displayNetWealth = false;

  AppThemeMode get appThemeMode => _themeMode;
  dynamic get themeMode {
    switch (_themeMode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.adaptive:
        return ThemeMode.system;
    }
  }

  Locale? get locale => _locale;
  String get fontName => _fontName;
  bool get displayNetWealth => _displayNetWealth;

  Future<void> init() async {
    _themeMode = await _settingsService.getThemeMode();
    _locale = const Locale('fr', 'FR');
    _fontName = await _settingsService.getAppFont();
    notifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    _themeMode = mode;
    await _settingsService.setThemeMode(mode);
    notifyListeners();
  }

  Future<void> setLocale(String? langCode) async {
    _locale = const Locale('fr', 'FR');
    await _settingsService.setLanguageCode('fr');
    notifyListeners();
  }

  Future<void> setFont(String fontName) async {
    _fontName = fontName;
    await _settingsService.setAppFont(fontName);
    notifyListeners();
  }

  dynamic getTextTheme([dynamic base]) {
    switch (_fontName) {
      case 'Inter':
        return GoogleFonts.interTextTheme(base);
      case 'Montserrat':
        return GoogleFonts.montserratTextTheme(base);
      case 'Plus Jakarta Sans':
        return GoogleFonts.plusJakartaSansTextTheme(base);
      default:
        return base ?? ThemeData.light().textTheme;
    }
  }
}
