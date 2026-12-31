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
  final BudgetService _budgetService = BudgetService();

  String _formatAmount(double amount, {bool includeSymbol = true}) {
    final formatter = NumberFormat("#,##0", "fr_FR");
    final formatted = formatter.format(amount);
    return includeSymbol ? "$formatted €" : formatted;
  }

  bool _isLoading = true;
  double _liquidityValue = 0.0;
  double _savingsValue = 0.0;
  double _monthlyExpenses = 0.0;
  double _passiveGains = 0.0;
  double _monthlyInvestment = 0.0;
  double _monthlyNetSalary = 0.0;

  @override
  void initState() {
    super.initState();
    _loadData();
    FinancialProfileManager().addListener(_loadData);
    DataSyncService().addListener(_loadData);
  }

  @override
  void dispose() {
    FinancialProfileManager().removeListener(_loadData);
    DataSyncService().removeListener(_loadData);
    super.dispose();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final liquidity = await _patrimoineService.getLiquidityValue();
      final savings = await _patrimoineService.getSavingsValue();
      final expenses = await _budgetService.getTotalOutgoings();
      final annualGains =
          await _patrimoineService.getEstimatedAnnualInvestmentGains();

      final manager = FinancialProfileManager();

      if (mounted) {
        setState(() {
          _liquidityValue = liquidity;
          _savingsValue = savings;
          _monthlyExpenses = expenses;
          _passiveGains = annualGains / 12;
          _monthlyInvestment = manager.monthlyInvestment;
          _monthlyNetSalary = manager.monthlyNetSalary;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double _calculateCoverage(double current, double target) {
    if (target <= 0) return 0.0;
    return (current / target).clamp(0.0, 1.0);
  }

  String _formatMonthsDuration(double months) {
    final int floorMonths = months.floor();
    return "$floorMonths mois";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    const colorBlue = Color(0xFF0D71EE);
    final l10n = AppLocalizations.of(context)!;

    if (_isLoading) {
      return Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF060B26) : const Color(0xFFF8FAFC),
        body: const Center(
          child: CircularProgressIndicator(color: colorBlue),
        ),
      );
    }

    // Calculations
    final totalEmergencyFund = _liquidityValue + _savingsValue;
    final monthsCovered =
        _monthlyExpenses > 0 ? totalEmergencyFund / _monthlyExpenses : 0.0;
    final emergencyProgress = (monthsCovered / 6.0).clamp(0.0, 1.0);

    String emergencyStatus;
    Color emergencyColor;
    if (monthsCovered < 3.0) {
      emergencyStatus = "Critique";
      emergencyColor = Colors.red;
    } else if (monthsCovered < 6.0) {
      emergencyStatus = "Correct";
      emergencyColor = Colors.orange;
    } else {
      emergencyStatus = "Excellent 🎉";
      emergencyColor = Colors.green;
    }

    final expenseProgress = _calculateCoverage(_passiveGains, _monthlyExpenses);
    final investmentProgress =
        _calculateCoverage(_passiveGains, _monthlyInvestment);
    final salaryProgress = _calculateCoverage(_passiveGains, _monthlyNetSalary);

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF060B26) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          color: Colors.white,
          backgroundColor: colorBlue,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header avec résumé proéminent (Gains mensuels & Somme totale fonds de sécurité)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "ANALYSE DE SANTÉ",
                          style: TextStyle(
                            color: isDark ? Colors.white38 : Colors.black38,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.navAnalysis,
                          style: TextStyle(
                            color:
                                isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Panneau d'en-tête proéminent (Gains mensuels & Fonds total) modernisé
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: isDark
                          ? [
                              const Color(0xFF0D71EE).withValues(alpha: 0.2),
                              const Color(0xFF7C3AED).withValues(alpha: 0.15),
                            ]
                          : [
                              const Color(0xFF0D71EE).withValues(alpha: 0.08),
                              const Color(0xFF67C6F2).withValues(alpha: 0.05),
                            ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF0D71EE).withValues(alpha: 0.3)
                          : const Color(0xFF0D71EE).withValues(alpha: 0.2),
                    ),
                    boxShadow: [
                      if (!isDark)
                        BoxShadow(
                          color: colorBlue.withValues(alpha: 0.08),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: colorBlue.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.trending_up_rounded,
                                    size: 14,
                                    color: colorBlue,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "GAINS MENSUELS",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _formatAmount(_passiveGains),
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: colorBlue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 45,
                        color: isDark
                            ? Colors.white12
                            : Colors.black.withValues(alpha: 0.08),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.teal.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.shield_outlined,
                                    size: 14,
                                    color: Colors.teal,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  "SÉCURITÉ",
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? Colors.white70
                                        : Colors.black54,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _formatAmount(totalEmergencyFund),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 1. Fonds de Sécurité
                _buildCompactCard(
                  context,
                  isDark: isDark,
                  icon: Icons.shield_outlined,
                  iconColor: Colors.teal,
                  title: "Fonds de Sécurité",
                  valueText: _formatMonthsDuration(monthsCovered),
                  subText: emergencyStatus,
                  badgeColor: emergencyColor,
                  progress: emergencyProgress,
                ),
                const SizedBox(height: 12),

                // 2. Couverture des Dépenses
                _buildCompactCard(
                  context,
                  isDark: isDark,
                  icon: Icons.shopping_cart_outlined,
                  iconColor: Colors.orange,
                  title: l10n.expenseCoverage,
                  valueText: "${(expenseProgress * 100).toStringAsFixed(0)} %",
                  subText: "Dépenses",
                  badgeColor: Colors.orange,
                  progress: expenseProgress,
                  targetText: "${_formatAmount(_monthlyExpenses)}/mois",
                ),
                const SizedBox(height: 12),

                // 3. Couverture du DCA
                _buildCompactCard(
                  context,
                  isDark: isDark,
                  icon: Icons.sync_alt_rounded,
                  iconColor: colorBlue,
                  title: l10n.investmentCoverage,
                  valueText:
                      "${(investmentProgress * 100).toStringAsFixed(0)} %",
                  subText: "DCA",
                  badgeColor: colorBlue,
                  progress: investmentProgress,
                  targetText: "${_formatAmount(_monthlyInvestment)}/mois",
                ),
                const SizedBox(height: 12),

                // 4. Couverture du Salaire
                _buildCompactCard(
                  context,
                  isDark: isDark,
                  icon: Icons.payments_outlined,
                  iconColor: const Color(0xFF8B5CF6),
                  title: l10n.salaryCoverage,
                  valueText: "${(salaryProgress * 100).toStringAsFixed(0)} %",
                  subText: "Salaire net",
                  badgeColor: const Color(0xFF8B5CF6),
                  progress: salaryProgress,
                  targetText: "${_formatAmount(_monthlyNetSalary)}/mois",
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCompactCard(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String valueText,
    required String subText,
    required Color badgeColor,
    required double progress,
    String? targetText,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.02) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.03),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 16),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  subText,
                  style: TextStyle(
                    color: badgeColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                valueText,
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              Text(
                targetText ??
                    "${(progress * 100).toStringAsFixed(0)}% de la cible",
                style: TextStyle(
                  fontSize: 11,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.black.withValues(alpha: 0.05),
              valueColor: AlwaysStoppedAnimation(badgeColor),
            ),
          ),
        ],
      ),
    );
  }
}
