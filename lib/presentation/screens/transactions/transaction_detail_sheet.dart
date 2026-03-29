import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../domain/models/transaction.dart';
import '../../../domain/models/category.dart';
import '../../providers/transaction_provider.dart';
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
  bool _isSplit = false;
  bool _isReimbursement = false;
  bool _smsRevealed = false;
  final TextEditingController _shareController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isSplit = widget.transaction.isSplit;
    _isReimbursement = widget.transaction.isReimbursement;
    if (_isSplit && widget.transaction.splitShare != null) {
      // In a real app we would format this nicely
      _shareController.text = widget.transaction.splitShare.toString();
    }
  }

  @override
  void dispose() {
    _shareController.dispose();
    super.dispose();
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
      Navigator.pop(context); // Close sheet
    }
  }

  void _recategorise() {
    // Open a Category Picker Sheet (stubbed here)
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
            children: [
              Text('Select Category', style: AppTextStyles.headingMedium),
              const SizedBox(height: 24),
              const Icon(Icons.grid_view,
                  size: 48,
                  color: AppTheme.accentAmber), // Placeholder for category grid
              const SizedBox(height: 16),
              Text('Pretend this is a grid of categories...',
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: AppTheme.textMuted)),
              const SizedBox(height: 32),
            ],
          ),
        );
      },
    );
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

          // Data Rows
          _buildDataRow('Date & Time',
              DateFormatter.formatDateTimeStr(widget.transaction.dateTime)),
          const SizedBox(height: 16),
          _buildDataRow(
              'Source',
              widget.transaction.source == TransactionSource.manual
                  ? 'Manual Entry'
                  : 'Bank SMS'),
          const SizedBox(height: 16),
          _buildCategoryRow(),
          const SizedBox(height: 16),

          if (widget.transaction.rawSms != null) ...[
            Text('Original SMS',
                style: AppTextStyles.labelSmall
                    .copyWith(color: AppTheme.textMuted)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () {
                // In production, we'd trigger local_auth here
                setState(() => _smsRevealed = !_smsRevealed);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.elevatedSurfaceColor,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: _smsRevealed
                    ? Text(
                        widget.transaction.rawSms!,
                        style: AppTextStyles.bodyMedium.copyWith(
                            color: AppTheme.textSecondary, height: 1.4),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.lock_outline,
                              color: AppTheme.textMuted),
                          const SizedBox(height: 8),
                          Text('Tap to unlock SMS',
                              style: AppTextStyles.bodyMedium
                                  .copyWith(color: AppTheme.textMuted)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 24),
          ],

          const Divider(color: AppTheme.borderColor),
          const SizedBox(height: 12),

          // Mark as split toggle row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Mark as split', style: AppTextStyles.bodyLarge),
              Switch(
                value: _isSplit,
                activeThumbColor: AppTheme.accentAmber,
                onChanged: (val) {
                  setState(() => _isSplit = val);
                },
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
            child: OutlinedButton(
              onPressed: _recategorise,
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppTheme.borderColor),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.chipRadius)),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text('Recategorise',
                  style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                setState(() => _isReimbursement = !_isReimbursement);
              },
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
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                _isReimbursement
                    ? 'Flagged as Reimbursement'
                    : 'Flag as reimbursement',
                style: TextStyle(
                    color: _isReimbursement
                        ? AppTheme.successGreen
                        : AppTheme.textPrimary,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),

          const SizedBox(height: 24),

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
            color: widget.category.color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            widget.category.name.toUpperCase(),
            style: AppTextStyles.labelSmall.copyWith(
                color: widget.category.color, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}
