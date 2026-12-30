class InvestmentAccountHistoryPoint {
  final int id;
  final DateTime createdAt;
  final int userInvestmentAccountId;
  final DateTime snapshotDate;
  final double cashBalance;
  final double positionsValue;
  final double totalValue;
  final double totalContribution;

  InvestmentAccountHistoryPoint({
    required this.id,
    required this.createdAt,
    required this.userInvestmentAccountId,
    required this.snapshotDate,
    required this.cashBalance,
    required this.positionsValue,
    required this.totalValue,
    required this.totalContribution,
  });

  factory InvestmentAccountHistoryPoint.fromMap(Map<String, dynamic> map) {
    return InvestmentAccountHistoryPoint(
      id: (map['id'] as num).toInt(),
      createdAt: DateTime.parse(map['created_at'] as String),
      userInvestmentAccountId:
          (map['user_investment_account_id'] as num).toInt(),
      snapshotDate: DateTime.parse(map['snapshot_date'] as String),
      cashBalance: (map['cash_balance'] as num?)?.toDouble() ?? 0.0,
      positionsValue: (map['positions_value'] as num?)?.toDouble() ?? 0.0,
      totalValue: (map['total_value'] as num?)?.toDouble() ?? 0.0,
      totalContribution: (map['total_contribution'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
