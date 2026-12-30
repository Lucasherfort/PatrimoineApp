import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../models/investments/investment_account_history_point.dart';
import '../../services/investment_service.dart';

class InvestmentPerformanceTab extends StatefulWidget {
  final int userInvestmentAccountId;

  const InvestmentPerformanceTab({
    super.key,
    required this.userInvestmentAccountId,
  });

  @override
  State<InvestmentPerformanceTab> createState() =>
      _InvestmentPerformanceTabState();
}

class _InvestmentPerformanceTabState extends State<InvestmentPerformanceTab> {
  final InvestmentService _investmentService = InvestmentService();
  List<InvestmentAccountHistoryPoint> historyPoints = [];
  bool isLoading = true;

  final NumberFormat _currency = NumberFormat.currency(
    locale: 'fr_FR',
    symbol: '€',
    decimalDigits: 0,
  );

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() => isLoading = true);
    final points = await _investmentService.getInvestmentAccountHistory(
      widget.userInvestmentAccountId,
    );
    if (!mounted) return;
    setState(() {
      historyPoints = points;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (historyPoints.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.show_chart_rounded,
                size: 64,
                color: isDark ? Colors.white30 : Colors.black26,
              ),
              const SizedBox(height: 16),
              Text(
                "Aucun historique de performance",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                "L'historique s'enrichira automatiquement au fil du temps lors des snapshots de vos comptes.",
                style: TextStyle(
                  fontSize: 14,
                  color: isDark ? Colors.white60 : Colors.black54,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final latest = historyPoints.last;
    final totalGain = latest.totalValue - latest.totalContribution;
    final roi = latest.totalContribution > 0
        ? (totalGain / latest.totalContribution) * 100
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // KPI Summary Cards
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  context,
                  title: "VALEUR TOTALE",
                  value: _currency.format(latest.totalValue),
                  color: const Color(0xFF0D71EE),
                  icon: Icons.account_balance_wallet,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  context,
                  title: "VERSEMENTS",
                  value: _currency.format(latest.totalContribution),
                  color: Colors.purple,
                  icon: Icons.savings_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildKpiCard(
                  context,
                  title: "PLUS-VALUE LATENTE",
                  value: _currency.format(totalGain),
                  color: totalGain >= 0 ? Colors.green : Colors.red,
                  icon: Icons.trending_up,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildKpiCard(
                  context,
                  title: "RENTABILITÉ",
                  value: "${roi >= 0 ? '+' : ''}${roi.toStringAsFixed(2)}%",
                  color: roi >= 0 ? Colors.green : Colors.red,
                  icon: Icons.percent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Chart Section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color:
                  isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.black.withValues(alpha: 0.05),
              ),
              boxShadow: [
                if (!isDark)
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Évolution",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    Row(
                      children: [
                        _buildLegendItem("Valeur", const Color(0xFF0D71EE)),
                        const SizedBox(width: 12),
                        _buildLegendItem("Versements", Colors.purple),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 260,
                  child: LineChart(_buildChartData(isDark)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildKpiCard(
    BuildContext context, {
    required String title,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.05) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : Colors.black.withValues(alpha: 0.05),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white54 : Colors.black54,
                    letterSpacing: 0.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: color.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  LineChartData _buildChartData(bool isDark) {
    final spotsValue = <FlSpot>[];
    final spotsContribution = <FlSpot>[];

    for (int i = 0; i < historyPoints.length; i++) {
      final point = historyPoints[i];
      final x = i.toDouble();
      spotsValue.add(FlSpot(x, point.totalValue));
      spotsContribution.add(FlSpot(x, point.totalContribution));
    }

    return LineChartData(
      lineTouchData: LineTouchData(
        handleBuiltInTouches: true,
        touchTooltipData: LineTouchTooltipData(
          getTooltipColor: (_) =>
              isDark ? const Color(0xFF334155) : Colors.white,
          getTooltipItems: (touchedSpots) {
            return touchedSpots.map((spot) {
              final index = spot.spotIndex;
              if (index < 0 || index >= historyPoints.length) return null;
              final point = historyPoints[index];
              final dateStr =
                  DateFormat('dd/MM/yyyy').format(point.snapshotDate);
              final isValue = spot.barIndex == 0;
              return LineTooltipItem(
                "$dateStr\n",
                TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                children: [
                  TextSpan(
                    text:
                        "${isValue ? 'Valeur' : 'Versements'} : ${_currency.format(spot.y)}",
                    style: TextStyle(
                      color: isValue ? const Color(0xFF0D71EE) : Colors.purple,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
            }).toList();
          },
        ),
      ),
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => FlLine(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.black.withValues(alpha: 0.04),
          strokeWidth: 1,
        ),
      ),
      titlesData: FlTitlesData(
        rightTitles:
            const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            interval: max(1, (historyPoints.length / 5).floor()).toDouble(),
            getTitlesWidget: (val, meta) {
              final idx = val.toInt();
              if (idx < 0 || idx >= historyPoints.length) {
                return const SizedBox();
              }
              final date = historyPoints[idx].snapshotDate;
              return Padding(
                padding: const EdgeInsets.only(top: 6.0),
                child: Text(
                  DateFormat('MM/yy').format(date),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                ),
              );
            },
          ),
        ),
        leftTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 45,
            getTitlesWidget: (val, meta) {
              if (val == 0) return const SizedBox();
              return Text(
                val >= 1000000
                    ? "${(val / 1000000).toStringAsFixed(1)}M"
                    : "${(val / 1000).toInt()}k",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
              );
            },
          ),
        ),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [
        // Total Value Line
        LineChartBarData(
          spots: spotsValue,
          isCurved: true,
          color: const Color(0xFF0D71EE),
          barWidth: 2.5,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(
            show: true,
            color: const Color(0xFF0D71EE).withValues(alpha: 0.1),
          ),
        ),
        // Total Contribution Line
        LineChartBarData(
          spots: spotsContribution,
          isCurved: true,
          color: Colors.purple,
          barWidth: 2,
          isStrokeCapRound: true,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: false),
        ),
      ],
    );
  }
}
