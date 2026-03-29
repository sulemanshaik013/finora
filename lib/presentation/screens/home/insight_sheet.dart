import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/insight.dart';

class InsightSheet extends StatelessWidget {
  final Insight insight;

  const InsightSheet({super.key, required this.insight});

  Color _getSeverityColor() {
    switch (insight.severity) {
      case InsightSeverity.warning:
        return AppTheme.dangerRed;
      case InsightSeverity.positive:
        return AppTheme.successGreen;
      case InsightSeverity.neutral:
        return AppTheme.accentAmber;
    }
  }

  IconData _getTypeIcon() {
    switch (insight.type) {
      case InsightType.categorySpike:
        return Icons.trending_up;
      case InsightType.topMerchant:
        return Icons.storefront;
      case InsightType.subscriptionTotal:
        return Icons.repeat;
      case InsightType.weekendVsWeekday:
        return Icons.calendar_month;
      case InsightType.savingsRate:
        return Icons.savings;
      case InsightType.budgetBreach:
        return Icons.warning_amber;
      case InsightType.lateNightSpend:
        return Icons.nightlight_round;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: AppTheme.elevatedSurfaceColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(_getTypeIcon(),
                        color: _getSeverityColor(), size: 20),
                  ),
                  const SizedBox(width: 12),
                  Text('Spending Insight',
                      style: AppTextStyles.labelMedium
                          .copyWith(color: AppTheme.textMuted)),
                ],
              ),
              IconButton(
                icon: const Icon(Icons.close, color: AppTheme.textMuted),
                onPressed: () => Navigator.pop(context),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Insight Title
          Text(insight.title,
              style: AppTextStyles.headingMedium
                  .copyWith(color: AppTheme.textPrimary)),
          const SizedBox(height: 32),

          // Chart Placeholder
          SizedBox(
            height: 200,
            child: insight.type == InsightType.categorySpike
                ? _buildBarChart()
                : _buildComparisonWidget(),
          ),

          const SizedBox(height: 32),

          // Insight Body
          Text(
            insight.body,
            style: AppTextStyles.bodyLarge
                .copyWith(color: AppTheme.textSecondary, height: 1.5),
          ),

          const SizedBox(height: 48),

          // Action Buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () {
                Navigator.pop(context);
                context.push(
                    '/onboarding/budget-setup'); // Will be settings/budget later
              },
              child: const Text('Set budget alert',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () {
                Navigator.pop(context);
                context.go('/transactions');
              },
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.accentAmber,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('See all related transactions',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildBarChart() {
    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: 100,
        minY: 0,
        titlesData: FlTitlesData(
          show: true,
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                if (value >= 0 && value < days.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Text(days[value.toInt()],
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted)),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        barGroups: [
          _makeBarGroup(0, 30),
          _makeBarGroup(1, 45),
          _makeBarGroup(2, 20),
          _makeBarGroup(3, 35),
          _makeBarGroup(4, 50),
          _makeBarGroup(5, 80), // The spike
          _makeBarGroup(6, 40),
        ],
      ),
    );
  }

  BarChartGroupData _makeBarGroup(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: x == 5 ? _getSeverityColor() : AppTheme.elevatedSurfaceColor,
          width: 24,
          borderRadius: BorderRadius.circular(4),
        )
      ],
    );
  }

  Widget _buildComparisonWidget() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('CURRENT',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Text('High',
                    style: AppTextStyles.headingMedium
                        .copyWith(color: _getSeverityColor())),
              ],
            ),
          ),
          Container(width: 1, color: AppTheme.borderColor),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('AVERAGE',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Text('Normal',
                    style: AppTextStyles.headingMedium
                        .copyWith(color: AppTheme.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
