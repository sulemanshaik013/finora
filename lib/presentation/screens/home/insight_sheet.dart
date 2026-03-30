import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/insight.dart';
import '../../../app_router.dart';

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
        return Icons.storefront_outlined;
      case InsightType.subscriptionTotal:
        return Icons.repeat;
      case InsightType.weekendVsWeekday:
        return Icons.calendar_month_outlined;
      case InsightType.savingsRate:
        return Icons.savings_outlined;
      case InsightType.budgetBreach:
        return Icons.warning_amber_rounded;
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

  Widget? _buildMetricChip() {
    final label = insight.metricLabel;
    if (label == null || label.isEmpty) return null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: _getSeverityColor().withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _getSeverityColor().withOpacity(0.3)),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: _getSeverityColor(),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final severityColor = _getSeverityColor();
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom +
        MediaQuery.of(context).padding.bottom;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, bottomPadding + 24),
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
                const SizedBox(height: 20),

                // Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: severityColor.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(_getTypeIcon(),
                              color: severityColor, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Spending Insight',
                          style: AppTextStyles.labelMedium
                              .copyWith(color: AppTheme.textMuted),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppTheme.textMuted, size: 20),
                      onPressed: () => Navigator.pop(context),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Insight Title
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        insight.title,
                        style: AppTextStyles.headingMedium
                            .copyWith(color: AppTheme.textPrimary),
                      ),
                    ),
                    if (_buildMetricChip() != null) ...[
                      const SizedBox(width: 12),
                      _buildMetricChip()!,
                    ],
                  ],
                ),
                const SizedBox(height: 20),

                _buildVisualCard(severityColor),
                const SizedBox(height: 20),

                Text(
                  insight.body,
                  style: AppTextStyles.bodyLarge
                      .copyWith(color: AppTheme.textSecondary, height: 1.6),
                ),

                const SizedBox(height: 28),
                const Divider(color: AppTheme.borderColor),
                const SizedBox(height: 20),

                // ── Action buttons ───────────────────────────
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.accentAmber,
                      foregroundColor: AppTheme.backgroundColor,
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.chipRadius)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/onboarding/budget-setup');
                    },
                    child: const Text('Set budget limit',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.borderColor),
                      shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.chipRadius)),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      context.go(AppRouter.transactions);
                    },
                    child: Text(
                      'See related transactions',
                      style: AppTextStyles.bodyMedium.copyWith(
                          color: AppTheme.accentAmber,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVisualCard(Color severityColor) {
    final hasMetric = insight.metricValue != null;
    final hasCompare = insight.compareValue != null;

    if (hasMetric && hasCompare) {
      // Two-value comparison card
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.elevatedSurfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                children: [
                  Text('THIS PERIOD',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted)),
                  const SizedBox(height: 8),
                  Text(
                    insight.metricLabel ??
                        insight.metricValue!.toStringAsFixed(0),
                    style: AppTextStyles.headingLarge
                        .copyWith(color: severityColor),
                  ),
                ],
              ),
            ),
            Container(width: 1, height: 40, color: AppTheme.borderColor),
            Expanded(
              child: Column(
                children: [
                  Text('LAST PERIOD',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted)),
                  const SizedBox(height: 8),
                  Text(
                    insight.compareValue!.toStringAsFixed(0),
                    style: AppTextStyles.headingLarge
                        .copyWith(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: severityColor.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: severityColor.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Icon(_getTypeIcon(), color: severityColor, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _severityLabel(),
                  style:
                      AppTextStyles.labelSmall.copyWith(color: severityColor),
                ),
                if (insight.metricLabel != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    insight.metricLabel!,
                    style: AppTextStyles.headingMedium
                        .copyWith(color: severityColor),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _severityLabel() {
    switch (insight.severity) {
      case InsightSeverity.warning:
        return 'NEEDS ATTENTION';
      case InsightSeverity.positive:
        return 'DOING WELL';
      case InsightSeverity.neutral:
        return 'FYI';
    }
  }
}
