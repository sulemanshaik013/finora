import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/transaction.dart';
import '../../../domain/models/category.dart';
import '../../../service_locator.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/app_button.dart';
import 'add_transaction_sheet.dart';

class ReviewTransactionsScreen extends StatefulWidget {
  const ReviewTransactionsScreen({super.key});

  @override
  State<ReviewTransactionsScreen> createState() =>
      _ReviewTransactionsScreenState();
}

class _ReviewTransactionsScreenState extends State<ReviewTransactionsScreen> {
  final int _currentIndex = 0;
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final categories = await ServiceLocator.categoryRepository.getAll();
    setState(() {
      _categories = categories;
    });
  }

  void _confirmCurrent(Transaction tx) {
    context.read<TransactionProvider>().confirm(tx);

    // Automatically advance or pop
    final unconfirmedCount =
        context.read<TransactionProvider>().unconfirmed.length;
    if (_currentIndex >= unconfirmedCount - 1) {
      if (context.mounted) context.pop();
    } else {
      // Because we just removed one, the next one shifts to our current index.
      // So no need to increment _currentIndex in this naive implementation.
      setState(() {});
    }
  }

  void _editCurrent(Transaction tx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddTransactionSheet(initialTransaction: tx),
    );
  }

  @override
  Widget build(BuildContext context) {
    final unconfirmedList = context.watch<TransactionProvider>().unconfirmed;

    // Safety check if we cleared them all while sheet or screen was up
    if (unconfirmedList.isEmpty) {
      // Use addPostFrameCallback to pop after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && context.canPop()) context.pop();
      });
      return const Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        body: Center(
            child: CircularProgressIndicator(color: AppTheme.accentAmber)),
      );
    }

    // Bound the index just in case
    final safeIndex =
        _currentIndex < unconfirmedList.length ? _currentIndex : 0;
    final tx = unconfirmedList[safeIndex];

    final category = _categories.firstWhere(
      (c) => c.id == tx.categoryId,
      orElse: () => Category(
          id: 8,
          name: 'Other',
          iconCodepoint: Icons.grid_view.codePoint,
          colorHex: '#B0BEC5',
          isSystem: true),
    );

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              color: AppTheme.accentAmber,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${unconfirmedList.length} new transactions need review',
                      style: AppTextStyles.bodyLarge.copyWith(
                          color: AppTheme.backgroundColor,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close,
                        color: AppTheme.backgroundColor),
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Center Review Card
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedSurfaceColor,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: category.color.withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        IconData(category.iconCodepoint,
                            fontFamily: 'MaterialIcons'),
                        color: category.color,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'SUGGESTED: ${category.name.toUpperCase()}',
                      style: AppTextStyles.labelSmall.copyWith(
                          color: AppTheme.textMuted, letterSpacing: 1.0),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      tx.merchantName,
                      style: AppTextStyles.displayLarge.copyWith(fontSize: 28),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      CurrencyFormatter.formatAmount(tx.effectiveAmount),
                      style: AppTextStyles.displayLarge
                          .copyWith(color: AppTheme.accentAmber),
                    ),
                    const SizedBox(height: 32),
                    const Divider(color: AppTheme.borderColor),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Date & Time',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppTheme.textMuted)),
                        Text(DateFormatter.formatDateTimeStr(tx.dateTime),
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppTheme.textSecondary)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Source',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppTheme.textMuted)),
                        Text(
                          tx.source == TransactionSource.sms
                              ? 'Bank (SMS)'
                              : (tx.source == TransactionSource.manual
                                  ? 'Manual'
                                  : 'CSV Import'),
                          style: AppTextStyles.bodyMedium
                              .copyWith(color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Bottom Buttons
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Edit',
                      isPrimary: false,
                      onPressed: () => _editCurrent(tx),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accentAmber,
                        foregroundColor: AppTheme.backgroundColor,
                        shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.chipRadius)),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: () => _confirmCurrent(tx),
                      child: const Icon(Icons.check, size: 28),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
