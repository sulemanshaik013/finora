import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/transaction.dart';
import '../../../domain/models/category.dart';
import '../../../service_locator.dart';
import '../../providers/transaction_provider.dart';
import '../../providers/insight_provider.dart';
import '../../widgets/common/confirmation_dialog.dart';

class TransactionDetailSheet extends StatefulWidget {
  final Transaction transaction;
  final Category category;

  const TransactionDetailSheet(
      {super.key, required this.transaction, required this.category});

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  late bool _isSplit;
  late bool _isReimbursement;
  late int _currentCategoryId;
  late Category _currentCategory;
  bool _smsRevealed = false;
  final TextEditingController _shareController = TextEditingController();
  List<Category> _allCategories = [];

  @override
  void initState() {
    super.initState();
    _isSplit = widget.transaction.isSplit;
    _isReimbursement = widget.transaction.isReimbursement;
    _currentCategoryId = widget.transaction.categoryId;
    _currentCategory = widget.category;
    if (_isSplit && widget.transaction.splitShare != null) {
      _shareController.text = widget.transaction.splitShare!.toStringAsFixed(2);
    }
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    final cats = await ServiceLocator.categoryRepository.getAll();
    if (mounted) setState(() => _allCategories = cats);
  }

  @override
  void dispose() {
    _shareController.dispose();
    super.dispose();
  }

  void _recategorise() {
    if (_allCategories.isEmpty) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.elevatedSurfaceColor,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Select Category', style: AppTextStyles.headingMedium),
              const SizedBox(height: 4),
              Text(
                'This will update all future transactions from '
                '"${widget.transaction.merchantName}".',
                style: AppTextStyles.bodyMedium
                    .copyWith(color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: _allCategories.length,
                itemBuilder: (_, i) {
                  final cat = _allCategories[i];
                  final isSelected = cat.id == _currentCategoryId;
                  return GestureDetector(
                    onTap: () async {
                      Navigator.pop(ctx);
                      await context
                          .read<TransactionProvider>()
                          .recategorise(widget.transaction, cat.id);
                      if (mounted) {
                        context.read<InsightProvider>().refresh();
                        setState(() {
                          _currentCategoryId = cat.id;
                          _currentCategory = cat;
                        });
                      }
                    },
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color:
                                cat.color.withOpacity(isSelected ? 0.25 : 0.12),
                            shape: BoxShape.circle,
                            border: isSelected
                                ? Border.all(color: cat.color, width: 2)
                                : null,
                          ),
                          child: Icon(
                            IconData(cat.iconCodepoint,
                                fontFamily: 'MaterialIcons'),
                            color: cat.color,
                            size: 22,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cat.name,
                          style: AppTextStyles.labelSmall.copyWith(
                            color:
                                isSelected ? cat.color : AppTheme.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _saveChanges() async {
    final double? share =
        _isSplit ? double.tryParse(_shareController.text.trim()) : null;

    final updated = widget.transaction.copyWith(
      isSplit: _isSplit,
      splitShare: share,
      isReimbursement: _isReimbursement,
      isConfirmed: true,
      categoryId: _currentCategoryId,
    );

    await ServiceLocator.transactionRepository.update(updated);

    if (mounted) {
      context.read<InsightProvider>().refresh(); // refresh insight cards
      Navigator.pop(context);
    }
  }

  void _confirmDelete() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (_) => const ConfirmationDialog(
        title: 'Delete Transaction',
        body:
            'Are you sure you want to delete this transaction? This action cannot be undone.',
        confirmLabel: 'Delete',
        isDestructive: true,
      ),
    );
    if (confirm == true && mounted) {
      context.read<TransactionProvider>().delete(widget.transaction.uuid);
      Navigator.pop(context);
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

          Center(
            child: Text(
              widget.transaction.merchantName,
              style: AppTextStyles.headingLarge,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              CurrencyFormatter.formatAmount(
                  widget.transaction.effectiveAmount),
              style: AppTextStyles.displayLarge
                  .copyWith(color: AppTheme.accentAmber),
            ),
          ),
          const SizedBox(height: 32),

          _buildDataRow('Date & Time',
              DateFormatter.formatDateTimeStr(widget.transaction.dateTime)),
          const SizedBox(height: 16),
          _buildDataRow(
            'Source',
            widget.transaction.source == TransactionSource.manual
                ? 'Manual Entry'
                : 'Bank SMS',
          ),
          const SizedBox(height: 16),
          _buildCategoryRow(),

          const SizedBox(height: 16),

          if (widget.transaction.rawSms != null) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => setState(() => _smsRevealed = !_smsRevealed),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedSurfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(
                    color: _smsRevealed
                        ? AppTheme.accentAmber.withOpacity(0.4)
                        : AppTheme.borderColor,
                  ),
                ),
                child: _smsRevealed
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Original SMS',
                                style: AppTextStyles.labelSmall
                                    .copyWith(color: AppTheme.textMuted),
                              ),
                              Icon(Icons.expand_less,
                                  size: 16, color: AppTheme.textMuted),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.transaction.rawSms!,
                            style: AppTextStyles.bodyMedium.copyWith(
                              color: AppTheme.textSecondary,
                              height: 1.5,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          const Icon(Icons.sms_outlined,
                              size: 16, color: AppTheme.textMuted),
                          const SizedBox(width: 8),
                          Text(
                            'Tap to view original SMS',
                            style: AppTextStyles.bodyMedium
                                .copyWith(color: AppTheme.textMuted),
                          ),
                          const Spacer(),
                          const Icon(Icons.expand_more,
                              size: 16, color: AppTheme.textMuted),
                        ],
                      ),
              ),
            ),
          ],

          const SizedBox(height: 24),
          const Divider(color: AppTheme.borderColor),
          const SizedBox(height: 12),

          // Mark as split
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Mark as split', style: AppTextStyles.bodyLarge),
              Switch(
                value: _isSplit,
                activeThumbColor: AppTheme.accentAmber,
                onChanged: (val) => setState(() => _isSplit = val),
              ),
            ],
          ),
          if (_isSplit) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Text('My Share: ₹ ', style: AppTextStyles.bodyLarge),
                SizedBox(
                  width: 100,
                  child: TextField(
                    controller: _shareController,
                    keyboardType: TextInputType.number,
                    style: AppTextStyles.bodyLarge
                        .copyWith(color: AppTheme.accentAmber),
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 4),
                      enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.borderColor)),
                      focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: AppTheme.accentAmber)),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _recategorise,
              icon: Icon(
                IconData(_currentCategory.iconCodepoint,
                    fontFamily: 'MaterialIcons'),
                color: _currentCategory.color,
                size: 18,
              ),
              label: Text(
                'Change category · ${_currentCategory.name}',
                style: const TextStyle(color: AppTheme.textPrimary),
              ),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.borderColor),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Flag as reimbursement
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () =>
                  setState(() => _isReimbursement = !_isReimbursement),
              style: OutlinedButton.styleFrom(
                side: BorderSide(
                    color: _isReimbursement
                        ? AppTheme.successGreen
                        : AppTheme.borderColor),
                backgroundColor: _isReimbursement
                    ? AppTheme.successGreen.withOpacity(0.1)
                    : Colors.transparent,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: Text(
                _isReimbursement
                    ? 'Flagged as Reimbursement ✓'
                    : 'Flag as reimbursement',
                style: TextStyle(
                    color: _isReimbursement
                        ? AppTheme.successGreen
                        : AppTheme.textPrimary,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Save changes button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saveChanges,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accentAmber,
                foregroundColor: AppTheme.backgroundColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
              ),
              child: const Text('Save changes',
                  style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 8),

          Center(
            child: TextButton(
              onPressed: _confirmDelete,
              child: Text(
                'Delete Transaction',
                style: AppTextStyles.bodyLarge.copyWith(
                    color: AppTheme.dangerRed, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildDataRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style:
                AppTextStyles.bodyMedium.copyWith(color: AppTheme.textMuted)),
        Text(value,
            style:
                AppTextStyles.bodyMedium.copyWith(color: AppTheme.textPrimary)),
      ],
    );
  }

  Widget _buildCategoryRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Category',
            style:
                AppTextStyles.bodyMedium.copyWith(color: AppTheme.textMuted)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _currentCategory.color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _currentCategory.name.toUpperCase(),
            style: AppTextStyles.labelSmall.copyWith(
                color: _currentCategory.color, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
