import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppThemeMode { light, dark, adaptive }

class SettingsService {
  static final SettingsService _instance = SettingsService._internal();
  factory SettingsService() => _instance;
  SettingsService._internal();

  static const String _keyThemeMode = 'theme_mode';
  static const String _keyLanguageCode = 'language_code';
  static const String _keyAppFont = 'app_font';
  static const String _keyMonthlyNetSalary = 'monthly_net_salary';
  static const String _keyMonthlyInvestment = 'monthly_investment';
  static const String _keyRetirementDesiredIncome = 'retirement_desired_income';
  static const String _keyRetirementEstimatedPension =
      'retirement_estimated_pension';
  static const String _keyRetirementSwr = 'retirement_swr';
  static const String _keyInflationRate = 'inflation_rate';
  static const String _keyNotificationsEnabled = 'notifications_enabled';

  Future<AppThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(_keyThemeMode);
    switch (value) {
      case 'light':
        return AppThemeMode.light;
      case 'dark':
        return AppThemeMode.dark;
      default:
        return AppThemeMode.adaptive;
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
  }

  ThemeMode mapToThemeMode(AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
        return ThemeMode.dark;
      case AppThemeMode.adaptive:
        return ThemeMode.system;
    }
  }

  Future<bool> areNotificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyNotificationsEnabled) ?? true;
  }

  Future<void> setNotificationsEnabled(bool val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNotificationsEnabled, val);
  }

  Future<String?> getLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLanguageCode);
  }

  Future<void> setLanguageCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguageCode, code);
  }

  Future<String> getAppFont() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAppFont) ?? 'Default';
  }

  Future<void> setAppFont(String fontName) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAppFont, fontName);
  }

  Future<double> getMonthlyNetSalary() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyMonthlyNetSalary) ?? 0.0;
  }

  Future<void> setMonthlyNetSalary(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyMonthlyNetSalary, val);
  }

  Future<double?> getMonthlyInvestment() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyMonthlyInvestment);
  }

  Future<void> setMonthlyInvestment(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyMonthlyInvestment, val);
  }

  Future<double> getRetirementDesiredIncome() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyRetirementDesiredIncome) ?? 0.0;
  }

  Future<void> setRetirementDesiredIncome(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyRetirementDesiredIncome, val);
  }

  Future<double> getRetirementEstimatedPension() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyRetirementEstimatedPension) ?? 0.0;
  }

  Future<void> setRetirementEstimatedPension(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyRetirementEstimatedPension, val);
  }

  Future<double> getRetirementSwr() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyRetirementSwr) ?? 4.0;
  }

  Future<void> setRetirementSwr(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyRetirementSwr, val);
  }

  Future<double> getInflationRate() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyInflationRate) ?? 2.0;
  }

  Future<void> setInflationRate(double val) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyInflationRate, val);
  }
}
