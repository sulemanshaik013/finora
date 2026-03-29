import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../domain/models/account.dart';
import '../../providers/account_provider.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';
import '../../../service_locator.dart';

class AccountManagementSheet extends StatefulWidget {
  const AccountManagementSheet({super.key});

  @override
  State<AccountManagementSheet> createState() => _AccountManagementSheetState();
}

class _AccountManagementSheetState extends State<AccountManagementSheet> {
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  AccountType _selectedType = AccountType.bank;

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _addAccount() async {
    final name = _nameController.text.trim();
    final balance = double.tryParse(_balanceController.text.trim()) ?? 0;

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an account name')),
      );
      return;
    }

    final newAcc = Account(
      uuid: ServiceLocator.transactionRepository.generateUuid(),
      name: name,
      balance: balance,
      type: _selectedType,
      colorHex: _getColorForType(_selectedType),
      lastUpdated: DateTime.now(),
    );

    await context.read<AccountProvider>().save(newAcc);
    _nameController.clear();
    _balanceController.clear();
    setState(() => _selectedType = AccountType.bank);
    
    if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account added successfully')),
      );
    }
  }

  String _getColorForType(AccountType type) {
    switch (type) {
      case AccountType.bank: return '#42A5F5';
      case AccountType.creditCard: return '#EF5350';
      case AccountType.wallet: return '#66BB6A';
      case AccountType.epf: return '#FFA726';
      case AccountType.other: return '#B0BEC5';
    }
  }

  void _onDelete(Account acc) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.elevatedSurfaceColor,
        title: Text('Remove Account?', style: AppTextStyles.headingSmall),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'What should we do with the transactions associated with "${acc.name}"?',
              style: AppTextStyles.bodyMedium,
            ),
            const SizedBox(height: 24),
            ListTile(
              title: const Text('Delete transactions'),
              subtitle: const Text('Completely removes all linked records.'),
              leading: const Icon(Icons.delete_forever, color: AppTheme.dangerRed),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(acc, deleteTransactions: true);
              },
            ),
            ListTile(
              title: const Text('Keep transactions'),
              subtitle: const Text('Transactions will stay but lose the link to this account.'),
              leading: const Icon(Icons.history, color: AppTheme.successGreen),
              onTap: () {
                Navigator.pop(context);
                _confirmDelete(acc, deleteTransactions: false);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Account acc, {required bool deleteTransactions}) async {
    await context.read<AccountProvider>().deleteAccountWithChoice(
      uuid: acc.uuid,
      deleteTransactions: deleteTransactions,
    );
    if (mounted) {
       ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Account "${acc.name}" removed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountProvider = context.watch<AccountProvider>();

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: AppTheme.backgroundColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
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
              
              Padding(
                padding: const EdgeInsets.only(left: 8, right: 24, top: 16),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.textSecondary),
                      child: const Text('Close', style: TextStyle(fontWeight: FontWeight.w500)),
                    ),
                    Expanded(
                      child: Text('Manage Accounts', style: AppTextStyles.headingSmall, textAlign: TextAlign.center),
                    ),
                    const SizedBox(width: 64),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    Text('EXISTING ACCOUNTS', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 16),
                    if (accountProvider.all.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32.0),
                        child: Center(
                          child: Text('No accounts configured.', style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textMuted)),
                        ),
                      )
                    else
                      ...accountProvider.all.map((acc) => Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.elevatedSurfaceColor,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: ListTile(
                          title: Text(acc.name, style: AppTextStyles.bodyLarge),
                          subtitle: Text(acc.type.name.toUpperCase(), style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRed, size: 20),
                            onPressed: () => _onDelete(acc),
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        ),
                      )),
                    
                    const SizedBox(height: 32),
                    const Divider(color: AppTheme.borderColor),
                    const SizedBox(height: 24),
                    
                    Text('ADD NEW ACCOUNT', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Account Name', 
                      placeholder: 'e.g., HDFC Salary',
                      controller: _nameController,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Initial Balance', 
                      placeholder: '₹ 0.00', 
                      keyboardType: TextInputType.number,
                      controller: _balanceController,
                    ),
                    const SizedBox(height: 24),
                    
                    Text('Account Type', style: AppTextStyles.bodyMedium),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: AccountType.values.map((type) {
                        final isSelected = _selectedType == type;
                        return ChoiceChip(
                          label: Text(type.name.toUpperCase()),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) setState(() => _selectedType = type);
                          },
                          selectedColor: AppTheme.accentAmber.withOpacity(0.2),
                          backgroundColor: AppTheme.elevatedSurfaceColor,
                          labelStyle: AppTextStyles.labelSmall.copyWith(
                            color: isSelected ? AppTheme.accentAmber : AppTheme.textSecondary,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        );
                      }).toList(),
                    ),
                    
                    const SizedBox(height: 48),
                    AppButton(
                      label: 'Add Account',
                      onPressed: _addAccount,
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
