import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../data/services/subscription_detection_service.dart';
import '../../../domain/models/category.dart';
import '../../../service_locator.dart';
import '../../providers/transaction_provider.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  final _detector = SubscriptionDetectionService();
  List<DetectedSubscription> _subscriptions = [];
  List<Category> _categories = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final txns = await ServiceLocator.transactionRepository.getAll();
    final cats = await ServiceLocator.categoryRepository.getAll();
    final subs = _detector.detect(txns);
    if (mounted) {
      setState(() {
        _subscriptions = subs;
        _categories = cats;
        _loading = false;
      });
    }
  }

  Category _categoryFor(int id) => _categories.firstWhere(
        (c) => c.id == id,
        orElse: () => Category(
            id: 8,
            name: 'Other',
            iconCodepoint: 0xe5c3,
            colorHex: '#B0BEC5',
            isSystem: true),
      );

  @override
  Widget build(BuildContext context) {
    // Re-detect whenever transactions change
    final txProvider = context.watch<TransactionProvider>();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
              child: Text('Subscriptions', style: AppTextStyles.displayLarge),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Recurring payments detected automatically',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppTheme.textSecondary),
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: _loading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppTheme.accentAmber))
                  : _buildContent(txProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(TransactionProvider txProvider) {
    if (_subscriptions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.autorenew, color: AppTheme.textMuted, size: 48),
              const SizedBox(height: 16),
              Text('No recurring payments detected yet',
                  style: AppTextStyles.headingSmall,
                  textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(
                'Subscriptions appear here once the same merchant '
                'charges you for 2 or more months.',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final totalMonthly =
        _subscriptions.fold<double>(0, (s, sub) => s + sub.typicalAmount);

    return RefreshIndicator(
      onRefresh: _load,
      color: AppTheme.accentAmber,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        children: [
          // Total header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.elevatedSurfaceColor,
              borderRadius: BorderRadius.circular(AppTheme.cardRadius),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Total subscriptions',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    Text(
                      CurrencyFormatter.formatAmount(totalMonthly),
                      style: AppTextStyles.headingLarge
                          .copyWith(color: AppTheme.accentAmber),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${_subscriptions.length} active',
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 4),
                    Text('per month',
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppTheme.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Subscription list
          ..._subscriptions.map((sub) => _buildSubscriptionTile(sub)),

          const SizedBox(height: 24),
          Text(
            'Detection: merchants recurring in 2+ of the last 3 months '
            'with consistent amounts (±15%).',
            style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSubscriptionTile(DetectedSubscription sub) {
    final cat = _categoryFor(sub.categoryId);
    final nextDueText = sub.estimatedNextDue != null
        ? 'Next: ${DateFormatter.formatDateTimeStr(sub.estimatedNextDue!)}'
        : 'Next date estimated';

    return GestureDetector(
      onTap: () => _showHistory(sub),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.elevatedSurfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          children: [
            // Category icon
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: cat.color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                IconData(cat.iconCodepoint, fontFamily: 'MaterialIcons'),
                color: cat.color,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            // Name + next due
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(sub.merchantName, style: AppTextStyles.bodyLarge),
                  const SizedBox(height: 2),
                  Text(nextDueText,
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textSecondary)),
                ],
              ),
            ),
            // Amount + months badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.formatAmount(sub.typicalAmount),
                  style: AppTextStyles.bodyLarge
                      .copyWith(color: AppTheme.accentAmber),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.successGreen.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${sub.consecutiveMonths}mo',
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppTheme.successGreen),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showHistory(DetectedSubscription sub) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.elevatedSurfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(sub.merchantName, style: AppTextStyles.headingMedium),
            const SizedBox(height: 4),
            Text(
              '${sub.consecutiveMonths} consecutive months detected',
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 20),
            ...sub.history.take(6).map((t) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(DateFormatter.formatDateTimeStr(t.dateTime),
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppTheme.textSecondary)),
                      Text(
                        CurrencyFormatter.formatAmount(t.effectiveAmount),
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
