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
  String _selectedFilter = 'MAX'; // '5J', '1M', '6M', '1A', '5A', 'MAX'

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

  List<InvestmentAccountHistoryPoint> get _filteredHistoryPoints {
    if (historyPoints.isEmpty) return [];
    if (_selectedFilter == 'MAX') return historyPoints;

    final latestDate = historyPoints.last.snapshotDate;
    Duration duration;
    switch (_selectedFilter) {
      case '5J':
        duration = const Duration(days: 5);
        break;
      case '1M':
        duration = const Duration(days: 30);
        break;
      case '6M':
        duration = const Duration(days: 180);
        break;
      case '1A':
        duration = const Duration(days: 365);
        break;
      case '5A':
        duration = const Duration(days: 1825);
        break;
      default:
        return historyPoints;
    }

    final thresholdDate = latestDate.subtract(duration);
    final filtered = historyPoints
        .where(
          (p) =>
              p.snapshotDate.isAfter(thresholdDate) ||
              p.snapshotDate.isAtSameMomentAs(thresholdDate),
        )
        .toList();

    return filtered.isNotEmpty ? filtered : historyPoints;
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                // Filtres temporels (5J, 1M, 6M, 1A, 5A, MAX)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children:
                        ['5J', '1M', '6M', '1A', '5A', 'MAX'].map((filter) {
                      final isSelected = _selectedFilter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => setState(() => _selectedFilter = filter),
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF0D71EE)
                                  : (isDark
                                      ? Colors.white.withValues(alpha: 0.05)
                                      : Colors.black.withValues(alpha: 0.03)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              filter,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? Colors.white
                                    : (isDark
                                        ? Colors.white60
                                        : Colors.black54),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 300,
                  child: LineChart(_buildChartData(isDark)),
                ),
                const SizedBox(height: 20),
                // Légende en bas du graph
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildLegendItem("Valorisation", const Color(0xFF0D71EE)),
                    const SizedBox(width: 24),
                    _buildLegendItem("Versements", Colors.purple),
                  ],
                ),
              ],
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
    final points = _filteredHistoryPoints;
    final spotsValue = <FlSpot>[];
    final spotsContribution = <FlSpot>[];

    for (int i = 0; i < points.length; i++) {
      final point = points[i];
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
              if (index < 0 || index >= points.length) return null;
              final point = points[index];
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
                        "${isValue ? 'Valorisation' : 'Versements'} : ${_currency.format(spot.y)}",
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
            interval: max(1, (points.length / 5).floor()).toDouble(),
            getTitlesWidget: (val, meta) {
              final idx = val.toInt();
              if (idx < 0 || idx >= points.length) {
                return const SizedBox();
              }
              final date = points[idx].snapshotDate;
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
