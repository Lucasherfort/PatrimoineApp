import 'package:flutter/material.dart';
import 'settings_service.dart';

class FinancialProfileManager with ChangeNotifier {
  static final FinancialProfileManager _instance =
      FinancialProfileManager._internal();
  factory FinancialProfileManager() => _instance;
  FinancialProfileManager._internal();

  final SettingsService _settingsService = SettingsService();

  double _monthlyNetSalary = 0.0;
  double _monthlyInvestment = 0.0;

  // Retraite
  double _retirementDesiredIncome = 0.0;
  double _retirementEstimatedPension = 0.0;
  double _retirementSwr = 4.0;
  double _inflationRate = 2.0;

  double get monthlyNetSalary => _monthlyNetSalary;
  double get monthlyInvestment => _monthlyInvestment;
  double get retirementDesiredIncome => _retirementDesiredIncome;
  double get retirementEstimatedPension => _retirementEstimatedPension;
  double get retirementSwr => _retirementSwr;
  double get inflationRate => _inflationRate;

  Future<void> init() async {
    _monthlyNetSalary = await _settingsService.getMonthlyNetSalary();
    _monthlyInvestment = await _settingsService.getMonthlyInvestment() ?? 0.0;
    _retirementDesiredIncome =
        await _settingsService.getRetirementDesiredIncome();
    _retirementEstimatedPension =
        await _settingsService.getRetirementEstimatedPension();
    _retirementSwr = await _settingsService.getRetirementSwr();
    _inflationRate = await _settingsService.getInflationRate();
    notifyListeners();
  }

  Future<void> setMonthlyNetSalary(double value) async {
    _monthlyNetSalary = value;
    await _settingsService.setMonthlyNetSalary(value);
    notifyListeners();
  }

  Future<void> setMonthlyInvestment(double value) async {
    _monthlyInvestment = value;
    await _settingsService.setMonthlyInvestment(value);
    notifyListeners();
  }

  Future<void> setRetirementDesiredIncome(double value) async {
    _retirementDesiredIncome = value;
    await _settingsService.setRetirementDesiredIncome(value);
    notifyListeners();
  }

  Future<void> setRetirementEstimatedPension(double value) async {
    _retirementEstimatedPension = value;
    await _settingsService.setRetirementEstimatedPension(value);
    notifyListeners();
  }

  Future<void> setRetirementSwr(double value) async {
    _retirementSwr = value;
    await _settingsService.setRetirementSwr(value);
    notifyListeners();
  }

  Future<void> setInflationRate(double value) async {
    _inflationRate = value;
    await _settingsService.setInflationRate(value);
    notifyListeners();
  }
}
