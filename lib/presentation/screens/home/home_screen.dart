import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../service_locator.dart';
import '../../../domain/models/insight.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/insight_provider.dart';
import 'insight_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isWeekly = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final insightProvider = context.read<InsightProvider>();
      if (insightProvider.isStale) {
        insightProvider.refresh();
      }
    });
  }

  void _showNotificationCenter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.elevatedSurfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(AppTheme.cardRadius)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Notifications', style: AppTextStyles.headingMedium),
              const SizedBox(height: 24),
              const Icon(Icons.notifications_off_outlined,
                  color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 16),
              Text('No new alerts',
                  style: AppTextStyles.bodyLarge
                      .copyWith(color: AppTheme.textSecondary)),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final insightProvider = context.watch<InsightProvider>();
    final bool isSyncing = txProvider.isSyncing;

    final String userName = ServiceLocator.hiveConfigStore.userName ?? 'User';
    final double income = ServiceLocator.hiveConfigStore.monthlyIncome ?? 0.0;

    final double spentThisMonth = txProvider.totalForCurrentMonth;
    final double spentToday = txProvider.totalForToday;
    final double spentThisYear = txProvider.totalForCurrentYear;

    final double incomePercentage =
        income > 0 ? (spentThisMonth / income).clamp(0.0, 1.0) : 0.0;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Welcome back,',
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppTheme.textSecondary)),
                      Text(userName,
                          style: AppTextStyles.headingLarge
                              .copyWith(color: AppTheme.textPrimary)),
                    ],
                  ),
                  Row(
                    children: [
                      // Sync SMS button — shows spinner while syncing
                      isSyncing
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppTheme.accentAmber,
                                ),
                              ),
                            )
                          : Tooltip(
                              message: 'Sync bank SMS',
                              child: IconButton(
                                icon: const Icon(Icons.sync,
                                    color: AppTheme.textPrimary),
                                onPressed: () => txProvider.syncFromSms(),
                              ),
                            ),
                      IconButton(
                        icon: const Icon(Icons.chat_bubble_outline,
                            color: AppTheme.textPrimary),
                        onPressed: () =>
                            context.push('${AppRouter.settings}/ai-assistant'),
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_none,
                            color: AppTheme.textPrimary),
                        onPressed: _showNotificationCenter,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),
              if (spentThisMonth == 0 && txProvider.all.isEmpty)
                _buildEmptyState(context, txProvider)
              else
                _buildStatsArea(spentThisMonth, incomePercentage, spentToday,
                    spentThisYear),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Insights Feed', style: AppTextStyles.headingSmall),
                  Container(
                    decoration: BoxDecoration(
                      color: AppTheme.elevatedSurfaceColor,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.borderColor),
                    ),
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'Weekly',
                          isSelected: _isWeekly,
                          onTap: () => setState(() => _isWeekly = true),
                        ),
                        _FilterChip(
                          label: 'Monthly',
                          isSelected: !_isWeekly,
                          onTap: () => setState(() => _isWeekly = false),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Expanded(
                child: (insightProvider.isLoading &&
                        insightProvider.insights.isEmpty)
                    ? const Center(
                        child: CircularProgressIndicator(
                            color: AppTheme.accentAmber))
                    : insightProvider.insights.isEmpty
                        ? Center(
                            child: Text(
                              'No active insights yet.\nScan SMS or add transactions.',
                              textAlign: TextAlign.center,
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: AppTheme.textMuted),
                            ),
                          )
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: insightProvider.insights.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final insight = insightProvider.insights[index];
                              return _InsightRow(insight: insight);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      BuildContext context, TransactionProvider txProvider) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        children: [
          const Icon(Icons.account_balance_wallet_outlined,
              size: 48, color: AppTheme.accentAmber),
          const SizedBox(height: 16),
          Text('Welcome to Fynnix', style: AppTextStyles.headingSmall),
          const SizedBox(height: 8),
          Text(
            'We couldn\'t find any bank SMS on your device yet. Start by adding a transaction or try our sample data.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium
                .copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => txProvider.scanSms(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.accentAmber),
                    foregroundColor: AppTheme.accentAmber,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Scan SMS'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    await txProvider.seedSampleData();
                    if (mounted) {
                      context.read<InsightProvider>().refresh();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentAmber,
                    foregroundColor: AppTheme.backgroundColor,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Seed Data'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatsArea(double spentThisMonth, double incomePercentage,
      double spentToday, double spentThisYear) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Container(
            height: 160,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.elevatedSurfaceColor,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('SPENT THIS MONTH',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppTheme.textMuted)),
                const SizedBox(height: 8),
                Text(
                  CurrencyFormatter.formatAmount(spentThisMonth),
                  style: AppTextStyles.headingLarge
                      .copyWith(color: AppTheme.accentAmber),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                LinearProgressIndicator(
                  value: incomePercentage,
                  backgroundColor: AppTheme.surfaceColor,
                  color: AppTheme.accentAmber,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(incomePercentage * 100).toInt()}% used',
                  style: AppTextStyles.bodySmall
                      .copyWith(color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 2,
          child: Column(
            children: [
              Container(
                height: 74,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedSurfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('TODAY',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatAmount(spentToday),
                      style: AppTextStyles.bodyLarge
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                height: 74,
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedSurfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('YEAR',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatAmountShort(spentThisYear),
                      style: AppTextStyles.bodyLarge
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip(
      {required this.label, required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.accentAmber.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            color: isSelected ? AppTheme.accentAmber : AppTheme.textSecondary,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  final Insight insight;

  const _InsightRow({required this.insight});

  @override
  Widget build(BuildContext context) {
    final severityColor = _getSeverityColor();

    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => InsightSheet(insight: insight),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.elevatedSurfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: severityColor.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(_getSeverityIcon(), color: severityColor, size: 20),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(insight.title,
                      style: AppTextStyles.bodyLarge
                          .copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    insight.body,
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppTheme.textSecondary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppTheme.textMuted),
          ],
        ),
      ),
    );
  }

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

  IconData _getSeverityIcon() {
    switch (insight.severity) {
      case InsightSeverity.warning:
        return Icons.warning_amber_rounded;
      case InsightSeverity.positive:
        return Icons.trending_up;
      case InsightSeverity.neutral:
        return Icons.info_outline;
    }
  }
}
