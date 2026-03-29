import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/transaction.dart';
import '../../../domain/models/category.dart';
import '../../../service_locator.dart';
import '../../providers/transaction_provider.dart';
import '../../widgets/common/empty_state.dart';
import 'add_transaction_sheet.dart';
import 'transaction_detail_sheet.dart';
import 'transaction_filter_sheet.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<int>? _selectedCategoryIds;
  DateTimeRange? _selectedDateRange;
  String? _selectedType;
  int _historyDays = 30; // Default view 30 days
  List<Category> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _searchController.addListener(() {
      context.read<TransactionProvider>().searchQuery = _searchController.text;
    });
  }

  Future<void> _loadCategories() async {
    final categories = await ServiceLocator.categoryRepository.getAll();
    setState(() {
      _categories = categories;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTransactionSheet(),
    );
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionFilterSheet(
        initialCategories: _selectedCategoryIds,
        initialDateRange: _selectedDateRange,
        initialType: _selectedType,
        onApply: (categories, dateRange, type) {
          setState(() {
            _selectedCategoryIds = categories;
            _selectedDateRange = dateRange;
            _selectedType = type;
          });
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final txProvider = context.watch<TransactionProvider>();
    final unconfirmedCount = txProvider.unconfirmed.length;

    final transactions = txProvider.filteredBy(
      searchQuery: _searchController.text,
      categoryId: _selectedCategoryIds?.isNotEmpty == true
          ? _selectedCategoryIds!.first
          : null, // Simplified for now
      // Future: add multiple categories support to Provider
      from: _selectedDateRange?.start ??
          DateTime.now().subtract(Duration(days: _historyDays)),
      to: _selectedDateRange?.end ?? DateTime.now(),
    );

    // Grouping stub:
    final Map<String, List<Transaction>> groupedTransactions = {};
    for (var tx in transactions) {
      final key = DateFormatter.formatRelative(tx.dateTime);
      groupedTransactions.putIfAbsent(key, () => []).add(tx);
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Transactions', style: AppTextStyles.displayLarge),
                  InkWell(
                    onTap: _showAddSheet,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.accentAmber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppTheme.accentAmber.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.add,
                              color: AppTheme.accentAmber, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            'Add New',
                            style: AppTextStyles.labelMedium.copyWith(
                                color: AppTheme.accentAmber,
                                fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: TextField(
                controller: _searchController,
                style: AppTextStyles.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'Search merchant or amount...',
                  hintStyle: AppTextStyles.bodyLarge
                      .copyWith(color: AppTheme.textMuted),
                  prefixIcon:
                      const Icon(Icons.search, color: AppTheme.textMuted),
                  filled: true,
                  fillColor: AppTheme.elevatedSurfaceColor,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Filter Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _showFilterSheet,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        color: _selectedCategoryIds != null ||
                                _selectedDateRange != null ||
                                _selectedType != null
                            ? AppTheme.accentAmber.withOpacity(0.1)
                            : AppTheme.elevatedSurfaceColor,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _selectedCategoryIds != null ||
                                    _selectedDateRange != null ||
                                    _selectedType != null
                                ? AppTheme.accentAmber.withOpacity(0.5)
                                : AppTheme.borderColor),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.filter_list,
                              color: _selectedCategoryIds != null ||
                                      _selectedDateRange != null ||
                                      _selectedType != null
                                  ? AppTheme.accentAmber
                                  : AppTheme.textPrimary,
                              size: 16),
                          const SizedBox(width: 6),
                          Text('Filters',
                              style: AppTextStyles.labelMedium.copyWith(
                                  color: _selectedCategoryIds != null ||
                                          _selectedDateRange != null ||
                                          _selectedType != null
                                      ? AppTheme.accentAmber
                                      : AppTheme.textPrimary)),
                        ],
                      ),
                    ),
                  ),
                  if (_selectedDateRange != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      'Filtered by Date',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Review Banner
            if (unconfirmedCount > 0)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                child: GestureDetector(
                  onTap: () => context.push('${AppRouter.transactions}/review'),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.accentAmber,
                      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            color: AppTheme.backgroundColor),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            '$unconfirmedCount new transactions need review',
                            style: AppTextStyles.bodyLarge.copyWith(
                                color: AppTheme.backgroundColor,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                        const Icon(Icons.chevron_right,
                            color: AppTheme.backgroundColor),
                      ],
                    ),
                  ),
                ),
              ),

            // Transactions List
            Expanded(
              child: transactions.isEmpty
                  ? EmptyState(
                      icon: Icons.receipt_long,
                      heading: 'No transactions found',
                      subtext: _searchController.text.isNotEmpty
                          ? 'Try adjusting your search or filters.'
                          : 'Transactions from your bank alerts will appear here.',
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24.0, vertical: 8.0),
                      itemCount: groupedTransactions.keys.length +
                          1, // +1 for Load More
                      itemBuilder: (context, index) {
                        if (index == groupedTransactions.keys.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24.0),
                            child: Center(
                              child: TextButton(
                                onPressed: () {
                                  setState(() {
                                    _historyDays += 90; // Load 3 more months
                                  });
                                },
                                child: Text('Load older transactions...',
                                    style: AppTextStyles.bodyMedium
                                        .copyWith(color: AppTheme.accentAmber)),
                              ),
                            ),
                          );
                        }

                        final dateStr =
                            groupedTransactions.keys.elementAt(index);
                        final dayTxs = groupedTransactions[dateStr]!;
                        final double dailyTotal = dayTxs.fold(
                            0, (sum, tx) => sum + tx.effectiveAmount);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 16.0),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    dateStr.toUpperCase(),
                                    style: AppTextStyles.labelSmall.copyWith(
                                        color: AppTheme.textMuted,
                                        letterSpacing: 0.5),
                                  ),
                                  Text(
                                    'Total: ${CurrencyFormatter.formatAmount(dailyTotal)}',
                                    style: AppTextStyles.labelSmall
                                        .copyWith(color: AppTheme.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            ...dayTxs.map((tx) => _TransactionRow(
                                  transaction: tx,
                                  category: _categories.firstWhere(
                                      (c) => c.id == tx.categoryId,
                                      orElse: () => Category(
                                          id: 8,
                                          name: 'Other',
                                          iconCodepoint:
                                              Icons.grid_view.codePoint,
                                          colorHex: '#B0BEC5',
                                          isSystem: true)),
                                )),
                          ],
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TransactionRow extends StatelessWidget {
  final Transaction transaction;
  final Category category;

  const _TransactionRow({required this.transaction, required this.category});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: AppTheme.backgroundColor,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (context) => TransactionDetailSheet(
              transaction: transaction, category: category),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24.0),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: category.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    IconData(category.iconCodepoint,
                        fontFamily: 'MaterialIcons'),
                    color: category.color,
                  ),
                ),
                if (!transaction.isConfirmed)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: AppTheme.accentAmber,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: AppTheme.backgroundColor, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.merchantName,
                          style: AppTextStyles.bodyLarge
                              .copyWith(fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (transaction.source == TransactionSource.sms &&
                          transaction.merchantName
                              .contains(RegExp(r'\b[A-Za-z]+\b'))) ...[
                        const SizedBox(width: 8),
                        // P2P badge logic based on prompt instructions
                        if (transaction.rawSms?.toLowerCase().contains('upi') ??
                            false)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.elevatedSurfaceColor,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text('P2P',
                                style: AppTextStyles.labelSmall.copyWith(
                                    color: AppTheme.textSecondary,
                                    fontSize: 9)),
                          ),
                      ]
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatSource(transaction.source),
                    style: AppTextStyles.bodySmall
                        .copyWith(color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyFormatter.formatAmount(transaction.effectiveAmount),
                  style: AppTextStyles.bodyLarge
                      .copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: category.color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    category.name.toUpperCase(),
                    style: AppTextStyles.labelSmall.copyWith(
                        color: category.color,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatSource(TransactionSource source) {
    if (source == TransactionSource.manual) return 'Manual';
    if (source == TransactionSource.csvImport) return 'CSV Import';
    return 'Bank - SMS'; // Simplified stub for prompt
  }
}
