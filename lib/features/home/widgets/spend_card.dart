import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/currency_formatter.dart';

class SpendCard extends StatelessWidget {
  final double currentAmount;
  final double previousAmount;
  final List<double> sparklineData;
  final String monthLabel;
  final double? budget;
  final VoidCallback? onEditBudget;

  const SpendCard({
    super.key,
    required this.currentAmount,
    required this.previousAmount,
    required this.sparklineData,
    required this.monthLabel,
    this.budget,
    this.onEditBudget,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = currentAmount <= previousAmount;
    final changeText =
        CurrencyFormatter.formatChange(currentAmount, previousAmount);

    return GestureDetector(
      onTap: onEditBudget,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: const Border(
            left: BorderSide(color: AppColors.primary, width: 4),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        monthLabel,
                        style: GoogleFonts.inter(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        CurrencyFormatter.format(currentAmount),
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            isPositive
                                ? Icons.arrow_downward
                                : Icons.arrow_upward,
                            color: isPositive
                                ? AppColors.positive
                                : AppColors.expenseRed,
                            size: 14,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$changeText vs last month',
                            style: GoogleFonts.inter(
                              color: isPositive
                                  ? AppColors.positive
                                  : AppColors.expenseRed,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (sparklineData.isNotEmpty)
                  SizedBox(
                    width: 80,
                    height: 50,
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: const FlTitlesData(show: false),
                        borderData: FlBorderData(show: false),
                        lineTouchData: const LineTouchData(enabled: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: sparklineData
                                .asMap()
                                .entries
                                .map((e) => FlSpot(e.key.toDouble(), e.value))
                                .toList(),
                            isCurved: true,
                            color: AppColors.primary,
                            barWidth: 2,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              color: AppColors.primary.withAlpha(50),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            _BudgetBar(spent: currentAmount, budget: budget),
          ],
        ),
      ),
    );
  }
}

class _BudgetBar extends StatelessWidget {
  final double spent;
  final double? budget;

  const _BudgetBar({required this.spent, required this.budget});

  @override
  Widget build(BuildContext context) {
    final b = budget;
    if (b == null) {
      return Row(
        children: [
          const Icon(Icons.flag_outlined, color: AppColors.primary, size: 16),
          const SizedBox(width: 6),
          Text(
            'Set a monthly budget',
            style: GoogleFonts.inter(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.primary, size: 18),
        ],
      );
    }

    final used = spent / b;
    final now = DateTime.now();
    final daysLeft = DateTime(now.year, now.month + 1, 0).day - now.day;
    final over = spent > b;
    final color = over
        ? AppColors.expenseRed
        : used >= 0.8
            ? AppColors.xpGold
            : AppColors.positive;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: used.clamp(0.0, 1.0),
            minHeight: 6,
            backgroundColor: AppColors.navBorder,
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          over
              ? '${CurrencyFormatter.format(spent - b)} over your ${CurrencyFormatter.format(b)} budget'
              : '${CurrencyFormatter.format(b - spent)} left of ${CurrencyFormatter.format(b)}'
                  '${daysLeft > 0 ? ' · $daysLeft days to go' : ' · last day'}',
          style:
              GoogleFonts.inter(color: AppColors.textSecondary, fontSize: 12),
        ),
      ],
    );
  }
}
