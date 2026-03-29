import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/transaction.dart';
import '../../../domain/models/category.dart';
import '../../../service_locator.dart';
import '../../providers/transaction_provider.dart';

class AddTransactionSheet extends StatefulWidget {
  final Transaction? initialTransaction;

  const AddTransactionSheet({super.key, this.initialTransaction});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _merchantController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  int _selectedCategoryId = 8; // Default to 'Other'
  List<Category> _categories = [];
  bool _isLoadingCategories = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    if (widget.initialTransaction != null) {
      final tx = widget.initialTransaction!;
      _merchantController.text = tx.merchantName;
      _amountController.text = tx.amount.toStringAsFixed(0);
      _noteController.text = tx.note ?? '';
      _selectedDate = tx.dateTime;
      _selectedCategoryId = tx.categoryId;
    }
  }

  Future<void> _loadCategories() async {
    final categories = await ServiceLocator.categoryRepository.getAll();
    if (mounted) {
      setState(() {
        _categories = categories;
        _isLoadingCategories = false;
      });
    }
  }

  @override
  void dispose() {
    _merchantController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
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
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  void _onSave() async {
    final merchant = _merchantController.text.trim();
    final amountText = _amountController.text.trim();
    final amount = double.tryParse(amountText) ?? 0;

    if (merchant.isEmpty || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please enter merchant and a valid amount')),
      );
      return;
    }

    final provider = context.read<TransactionProvider>();

    if (widget.initialTransaction != null) {
      // Update existing
      final updatedTx = widget.initialTransaction!.copyWith(
        merchantName: merchant,
        amount: amount,
        categoryId: _selectedCategoryId,
        dateTime: _selectedDate,
        note: _noteController.text.trim(),
        isConfirmed: true, // Auto-confirm on manual save/edit
      );
      await ServiceLocator.transactionRepository.update(updatedTx);
    } else {
      // Create new
      final newTx = Transaction(
        uuid: ServiceLocator.transactionRepository.generateUuid(),
        merchantName: merchant,
        amount: amount,
        categoryId: _selectedCategoryId,
        dateTime: _selectedDate,
        source: TransactionSource.manual,
        isConfirmed: true,
        note: _noteController.text.trim(),
      );
      await provider.save(newTx);
    }

    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.backgroundColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            const SizedBox(height: 12),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Cancel',
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppTheme.textSecondary)),
                  ),
                  Expanded(
                    child: Text(
                      widget.initialTransaction == null
                          ? 'New Transaction'
                          : 'Edit Entry',
                      style: AppTextStyles.headingSmall,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  TextButton(
                    onPressed: _onSave,
                    child: Text('Save',
                        style: AppTextStyles.bodyMedium.copyWith(
                            color: AppTheme.accentAmber,
                            fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Amount Input
                  Center(
                    child: Column(
                      children: [
                        Text('AMOUNT',
                            style: AppTextStyles.labelSmall
                                .copyWith(color: AppTheme.textMuted)),
                        const SizedBox(height: 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                              minWidth: 100, maxWidth: 300),
                          child: TextField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            textAlign: TextAlign.center,
                            style: AppTextStyles.displayLarge.copyWith(
                                fontSize: 48, color: AppTheme.accentAmber),
                            decoration: const InputDecoration(
                              prefixText: '₹ ',
                              border: InputBorder.none,
                              hintText: '0',
                              hintStyle: TextStyle(color: AppTheme.textMuted),
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d+\.?\d{0,2}')),
                            ],
                            autofocus: widget.initialTransaction == null,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Merchant Field
                  Text('MERCHANT / PAYEE',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted)),
                  TextField(
                    controller: _merchantController,
                    style: AppTextStyles.bodyLarge,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Starbucks, Zomato',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                      enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.borderColor)),
                      focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.accentAmber)),
                    ),
                    textCapitalization: TextCapitalization.words,
                  ),

                  const SizedBox(height: 24),

                  // Category Selector
                  Text('CATEGORY',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted)),
                  const SizedBox(height: 12),
                  _isLoadingCategories
                      ? const CircularProgressIndicator()
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _categories.map((cat) {
                              final isSelected = _selectedCategoryId == cat.id;
                              return Padding(
                                padding: const EdgeInsets.only(right: 12.0),
                                child: ChoiceChip(
                                  label: Text(cat.name),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    if (selected)
                                      setState(
                                          () => _selectedCategoryId = cat.id);
                                  },
                                  selectedColor: cat.color.withOpacity(0.2),
                                  backgroundColor:
                                      AppTheme.elevatedSurfaceColor,
                                  labelStyle: AppTextStyles.labelSmall.copyWith(
                                    color: isSelected
                                        ? cat.color
                                        : AppTheme.textSecondary,
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                  avatar: Icon(
                                    IconData(cat.iconCodepoint,
                                        fontFamily: 'MaterialIcons'),
                                    color: isSelected
                                        ? cat.color
                                        : AppTheme.textMuted,
                                    size: 16,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                        color: isSelected
                                            ? cat.color.withOpacity(0.5)
                                            : AppTheme.borderColor),
                                  ),
                                  showCheckmark: false,
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                  const SizedBox(height: 24),

                  // Date Picker
                  Text('DATE',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted)),
                  InkWell(
                    onTap: _selectDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12.0),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 18, color: AppTheme.textMuted),
                          const SizedBox(width: 12),
                          Text(
                            DateFormat('EEEE, MMMM d, y').format(_selectedDate),
                            style: AppTextStyles.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Note Field
                  Text('NOTE (OPTIONAL)',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted)),
                  TextField(
                    controller: _noteController,
                    style: AppTextStyles.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Add context...',
                      hintStyle: TextStyle(color: AppTheme.textMuted),
                      enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.borderColor)),
                      focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.accentAmber)),
                    ),
                    maxLines: null,
                  ),

                  const SizedBox(height: 48),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
