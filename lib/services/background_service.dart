import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'investment_service.dart';
import 'package:intl/intl.dart';
import 'dart:io';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Initialisation Supabase (si pas déjà fait)
      try {
        await Supabase.initialize(
          url: 'https://hkwrmzubtmdoolleqnyt.supabase.co',
          publishableKey:
              'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imhrd3JtenVidG1kb29sbGVxbnl0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjgwNTk3NTIsImV4cCI6MjA4MzYzNTc1Mn0.5h6Fcn5MmrEun3OutmI12M8_gk8LFr5WeZomK-fl9FA',
        );
      } catch (e) {
        // Déjà initialisé ou erreur mineure, on ignore
      }

      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return true;

      // Enregistrement automatique du snapshot du jour dans investment_account_history
      final investmentService = InvestmentService();
      final accounts = await investmentService.getUserInvestmentAccounts();
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

      for (final account in accounts) {
        final positions =
            await investmentService.getInvestmentPositions(account.id);
        final positionsValue =
            positions.fold(0.0, (sum, p) => sum + p.totalValue);
        final totalValue = account.cashBalance + positionsValue;

        try {
          await Supabase.instance.client
              .from('investment_account_history')
              .upsert({
            'user_investment_account_id': account.id,
            'snapshot_date': todayStr,
            'cash_balance': account.cashBalance,
            'positions_value': positionsValue,
            'total_value': totalValue,
            'total_contribution': account.cumulativeDeposits,
          }, onConflict: 'user_investment_account_id, snapshot_date');
        } catch (err) {
          debugPrint(
              'Erreur upsert investment_account_history background: $err');
        }
      }

      return true;
    } catch (e) {
      return true;
    }
  });
}

class BackgroundService {
  static final BackgroundService _instance = BackgroundService._internal();
  factory BackgroundService() => _instance;
  BackgroundService._internal();

  bool get _isSupported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (!_isSupported) return;
    await Workmanager().initialize(callbackDispatcher);
  }

  Future<void> registerDailyTask() async {
    if (!_isSupported) return;
    await Workmanager().cancelByUniqueName("daily-wealth-check");

    await Workmanager().registerPeriodicTask(
      "daily-wealth-check",
      "daily-wealth-check-task",
      frequency: const Duration(hours: 24),
      initialDelay: _calculateInitialDelay(),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
    );
  }

  Future<void> cancelDailyTask() async {
    if (!_isSupported) return;
    await Workmanager().cancelByUniqueName("daily-wealth-check");
  }

  Duration _calculateInitialDelay() {
    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, 19, 0);

    if (target.isBefore(now)) {
      target = target.add(const Duration(days: 1));
    }

    return target.difference(now);
  }
}
