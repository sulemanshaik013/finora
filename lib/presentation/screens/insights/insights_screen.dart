import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../domain/models/insight.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/transaction.dart';
import '../../../service_locator.dart';
import '../../providers/account_provider.dart';
import '../../providers/insight_provider.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/section_header.dart';
import '../../widgets/insight/account_card.dart';
import 'account_management_sheet.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  DateTime _selectedMonth = DateTime.now();
  List<Category> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await ServiceLocator.categoryRepository.getAll();
    if (mounted) {
      setState(() {
        _categories = cats;
        _isLoadingCategories = false;
      });
    }
  }

  void _showAccountManagement() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AccountManagementSheet(),
    );
  }

  Future<void> _selectMonth() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDatePickerMode: DatePickerMode.year,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppTheme.accentAmber,
              onPrimary: AppTheme.backgroundColor,
              surface: AppTheme.elevatedSurfaceColor,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _selectedMonth = DateTime(picked.year, picked.month);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountProvider = context.watch<AccountProvider>();
    final insightProvider = context.watch<InsightProvider>();
    final txProvider = context.watch<TransactionProvider>();

    // Filter transactions for the selected month
    final firstDay = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    final lastDay =
        DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0, 23, 59, 59);
    final monthTxns = txProvider.filteredBy(from: firstDay, to: lastDay);

    final currentMonthTotal =
        monthTxns.fold(0.0, (sum, t) => sum + t.effectiveAmount);

    // Get behavioral insights
    final behavioralInsights = insightProvider.insights;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Analytics', style: AppTextStyles.displayLarge),
                    InkWell(
                      onTap: _selectMonth,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.elevatedSurfaceColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: Row(
                          children: [
                            Text(
                              DateFormat('MMM yyyy').format(_selectedMonth),
                              style: AppTextStyles.labelMedium.copyWith(
                                  color: AppTheme.accentAmber,
                                  fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.calendar_today,
                                color: AppTheme.accentAmber, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 32),

                // My Accounts Section
                SectionHeader(
                  label: 'My Accounts',
                  trailing: GestureDetector(
                    onTap: _showAccountManagement,
                    child: Text('Edit',
                        style: AppTextStyles.labelMedium.copyWith(
                            color: AppTheme.accentAmber,
                            fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 160,
                  child: accountProvider.all.isEmpty
                      ? Center(
                          child: Text(
                            'No accounts added yet.',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppTheme.textMuted),
                          ),
                        )
                      : ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: accountProvider.all.length,
                          itemBuilder: (context, index) {
                            return AccountCard(
                                account: accountProvider.all[index]);
                          },
                        ),
                ),
                const SizedBox(height: 32),

                // Where Your Money Goes Section
                const SectionHeader(label: 'Where Your Money Goes'),
                const SizedBox(height: 24),
                if (currentMonthTotal == 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: AppTheme.elevatedSurfaceColor,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: Text('Not enough data for this month.',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppTheme.textMuted)),
                    ),
                  )
                else if (!_isLoadingCategories)
                  _buildDoughnutChart(currentMonthTotal, monthTxns)
                else
                  const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.accentAmber)),

                const SizedBox(height: 32),

                // Behavioral Patterns Section
                const SectionHeader(label: 'Behavioral Patterns'),
                const SizedBox(height: 16),
                if (behavioralInsights.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24.0),
                    child: Center(
                      child: Text(
                        'Keep using Fynnix to generate behavioral insights.',
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppTheme.textMuted),
                      ),
                    ),
                  )
                else
                  ...behavioralInsights
                      .map((insight) => _buildBehavioralCard(insight)),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDoughnutChart(double total, List<Transaction> monthTxns) {
    if (total == 0 || _categories.isEmpty) return const SizedBox.shrink();

    // Group transactions by category ID
    final Map<int, double> categoryTotals = {};
    for (final tx in monthTxns) {
      categoryTotals[tx.categoryId] =
          (categoryTotals[tx.categoryId] ?? 0) + tx.effectiveAmount;
    }

    // Sort categories descending by spend amount
    final sortedEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final List<PieChartSectionData> sections = [];
    final List<Widget> legendItems = [];

    for (var i = 0; i < sortedEntries.length; i++) {
      final entry = sortedEntries[i];
      final catId = entry.key;
      final amount = entry.value;

      // Find category info
      final category = _categories.firstWhere((c) => c.id == catId,
          orElse: () => Category(
              id: 8,
              name: 'Other',
              iconCodepoint: Icons.category.codePoint,
              colorHex: '#B0BEC5',
              isSystem: true));

      final percentage = (amount / total) * 100;

      sections.add(PieChartSectionData(
        color: category.color,
        value: percentage,
        title: '', // Handled by legend below
        radius: 20,
      ));

      // Generate up to 4 legend items
      if (i < 4) {
        legendItems.add(_buildLegendItem(category.color, category.name,
            '${percentage.toStringAsFixed(0)}%'));
      }
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 4,
                    centerSpaceRadius: 60,
                    startDegreeOffset: -90,
                    sections: sections,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('SPENT',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatAmountShort(total),
                      style: AppTextStyles.headingMedium
                          .copyWith(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          // Legend Wrap
          Wrap(
            spacing: 16,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: legendItems,
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, String percentage) {
    return SizedBox(
      width: 120,
      child: Row(
        children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppTheme.textMuted),
                  overflow: TextOverflow.ellipsis)),
          Text(percentage,
              style: AppTextStyles.bodyMedium
                  .copyWith(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildBehavioralCard(Insight insight) {
    Color getSeverityColor() {
      switch (insight.severity) {
        case InsightSeverity.warning:
          return AppTheme.dangerRed;
        case InsightSeverity.positive:
          return AppTheme.successGreen;
        case InsightSeverity.neutral:
          return AppTheme.accentAmber;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: getSeverityColor().withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _iconForType(insight.type),
              color: getSeverityColor(),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(insight.title,
                    style: AppTextStyles.bodyLarge
                        .copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(insight.body,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForType(InsightType type) {
    switch (type) {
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
      case InsightType.budgetAlert:
        return Icons.notifications_active_outlined;
      case InsightType.cashflow:
        return Icons.account_balance_wallet_outlined;
      case InsightType.monthOverMonth:
        return Icons.compare_arrows;
      case InsightType.unusualTransaction:
        return Icons.error_outline;
      case InsightType.duplicateCharge:
        return Icons.content_copy_outlined;
      case InsightType.refundTracking:
        return Icons.undo_outlined;
      case InsightType.p2pTransfer:
        return Icons.people_outline;
      case InsightType.atmWithdrawal:
        return Icons.atm_outlined;
      case InsightType.internationalSpend:
        return Icons.flight_outlined;
      case InsightType.balanceRunway:
        return Icons.hourglass_bottom_outlined;
      case InsightType.merchantLoyalty:
        return Icons.loyalty_outlined;
      case InsightType.velocityAlert:
        return Icons.speed_outlined;
      case InsightType.commitmentLoad:
        return Icons.lock_clock_outlined;
      case InsightType.morningSpend:
        return Icons.wb_sunny_outlined;
      case InsightType.noSpendStreak:
        return Icons.emoji_events_outlined;
    }
  }
}
