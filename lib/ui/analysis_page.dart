import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../services/patrimoine_service.dart';
import '../services/budget_service.dart';
import '../services/financial_profile_manager.dart';
import '../services/data_sync_service.dart';

class AnalysisPage extends StatefulWidget {
  const AnalysisPage({super.key});

  @override
  State<AnalysisPage> createState() => _AnalysisPageState();
}

class _AnalysisPageState extends State<AnalysisPage> {
  final PatrimoineService _patrimoineService = PatrimoineService();

  String _formatAmount(double amount, {bool includeSymbol = true}) {
    final formatter = NumberFormat("#,##0", "fr_FR");
    final formatted = formatter
        .format(amount)
        .replaceAll(RegExp(r'[\s\u00A0\u202F]'), '\u2007');
    return includeSymbol ? "$formatted €" : formatted;
  }

  bool _isLoading = true;

  // Data
  double _passiveGains = 0;
  double _totalExpenses = 0;
  double _monthlyInvestment = 0;
  double _monthlyNetSalary = 0;

  @override
  void initState() {
    super.initState();
    _loadAllData();
    FinancialProfileManager().addListener(_loadAllData);
    DataSyncService().addListener(_loadAllData);
  }

  @override
  void dispose() {
    FinancialProfileManager().removeListener(_loadAllData);
    DataSyncService().removeListener(_loadAllData);
    super.dispose();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final annualGains =
          await _patrimoineService.getEstimatedAnnualInvestmentGains();

      final manager = FinancialProfileManager();
      final monthlyInv = manager.monthlyInvestment;
      final monthlySalary = manager.monthlyNetSalary;

      await _patrimoineService.getInvestmentsValue();
      await _patrimoineService.getNetPatrimoine();
      final expenses = await BudgetService().getTotalOutgoings();

      if (mounted) {
        setState(() {
          _passiveGains = annualGains / 12;
          _monthlyInvestment = monthlyInv;
          _monthlyNetSalary = monthlySalary;
          _totalExpenses = expenses;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF060B26) : const Color(0xFFF8FAFC),
        body: const Center(
          child: CircularProgressIndicator(color: Color(0xFF0D71EE)),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF060B26) : const Color(0xFFF8FAFC),
      body: Stack(
        children: [
          // --- BACKGROUND HALOS ---
          Positioned(
            top: -50,
            right: -100,
            child: RepaintBoundary(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(
                    0xFF0D71EE,
                  ).withValues(alpha: isDark ? 0.12 : 0.07),
                ),
              ),
            ),
          ),

          SafeArea(
            child: RefreshIndicator(
              onRefresh: _loadAllData,
              color: Colors.white,
              backgroundColor: const Color(0xFF0D71EE),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(isDark),
                    const SizedBox(height: 24),

                    // Gains Hero
                    _buildGainsHero(context),
                    const SizedBox(height: 32),

                    // 1. Couverture des dépenses
                    _buildIndicatorCard(
                      title: AppLocalizations.of(context)!.expenseCoverage,
                      subtitle: "Gains passifs vs Dépenses totales",
                      current: _passiveGains,
                      target: _totalExpenses,
                      icon: Icons.shopping_cart_outlined,
                      color: Colors.orange,
                      unit: "€/mois",
                    ),
                    const SizedBox(height: 16),

                    // 2. Couverture du DCA (Point de croisement)
                    _buildIndicatorCard(
                      title: AppLocalizations.of(context)!.investmentCoverage,
                      subtitle: "Gains passifs vs Montant investi (DCA)",
                      current: _passiveGains,
                      target: _monthlyInvestment,
                      icon: Icons.sync_alt_rounded,
                      color: const Color(0xFF0D71EE),
                      unit: "€/mois",
                    ),
                    const SizedBox(height: 16),

                    // 3. Couverture du Salaire
                    _buildIndicatorCard(
                      title: AppLocalizations.of(context)!.salaryCoverage,
                      subtitle: "Gains passifs vs Salaire net mensuel",
                      current: _passiveGains,
                      target: _monthlyNetSalary,
                      icon: Icons.payments_outlined,
                      color: const Color(0xFF8B5CF6),
                      unit: "€/mois",
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGainsHero(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.02)
            : Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        ),
      ),
      child: Column(
        children: [
          Text(
            AppLocalizations.of(context)!.monthlyGains,
            style: TextStyle(
              color: isDark ? Colors.white38 : Colors.black38,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          RepaintBoundary(
            child: ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [Color(0xFF0D71EE), Color(0xFF67C6F2)],
              ).createShader(bounds),
              child: Text(
                _formatAmount(_passiveGains),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            AppLocalizations.of(context)!.averageGenerated,
            style: TextStyle(
              color: isDark ? Colors.white24 : Colors.black26,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.analysisTitle,
          style: TextStyle(
            color:
                isDark ? Colors.white.withValues(alpha: 0.4) : Colors.black38,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.navAnalysis,
          style: TextStyle(
            color: isDark ? Colors.white : const Color(0xFF0F172A),
            fontSize: 26,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
          ),
        ),
      ],
    );
  }

  Widget _buildIndicatorCard({
    required String title,
    required String subtitle,
    required double current,
    required double target,
    required IconData icon,
    required Color color,
    required String unit,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double progress =
        target > 0 ? (current / target).clamp(0.0, 1.0) : 0.0;
    final bool isAchieved = target > 0 && current >= target;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.03),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                    ),
                  ],
                ),
              ),
              if (isAchieved)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    "Atteint 🎉",
                    style: TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "${(progress * 100).toStringAsFixed(0)} %",
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: color,
                ),
              ),
              Text(
                "Cible : ${_formatAmount(target)} $unit",
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.05),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ],
      ),
    );
  }
}
