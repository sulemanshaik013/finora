import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import 'package:provider/provider.dart';
import '../../providers/user_provider.dart';
import '../../../service_locator.dart';
import '../../widgets/common/confirmation_dialog.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
  }

  void _updateName(String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: Text('Edit Name', style: AppTextStyles.headingMedium),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: AppTextStyles.bodyLarge,
          decoration: InputDecoration(
            hintText: 'Enter your name',
            hintStyle:
                AppTextStyles.bodyLarge.copyWith(color: AppTheme.textMuted),
            enabledBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.borderColor)),
            focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppTheme.accentAmber)),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                Provider.of<UserProvider>(context, listen: false)
                    .updateUserName(newName);
                Navigator.pop(context);
              }
            },
            child: const Text('Save',
                style: TextStyle(color: AppTheme.accentAmber)),
          ),
        ],
      ),
    );
  }

  void _deleteAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => const ConfirmationDialog(
        title: 'Delete All Data',
        body:
            'This will permanently delete all your transactions, budgets, and settings. This cannot be undone.',
        confirmLabel: 'Delete Everything',
        isDestructive: true,
      ),
    );

    if (confirm == true) {
      await ServiceLocator.appResetService.wipeAllData();
      if (mounted) {
        context.go('/onboarding/welcome');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<UserProvider>(
      builder: (context, userProvider, child) {
        return Scaffold(
          backgroundColor: AppTheme.backgroundColor,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Settings', style: AppTextStyles.displayLarge),
                  const SizedBox(height: 32),
                  _buildSectionCard([
                    _buildSettingRow(
                      label: 'NAME',
                      value: userProvider.userName,
                      onTap: () => _updateName(userProvider.userName),
                      trailing: const Icon(Icons.edit,
                          size: 16, color: AppTheme.accentAmber),
                    ),
                    const Divider(color: AppTheme.borderColor),
                    _buildSettingRow(
                      label: 'MONTHLY INCOME',
                      value: CurrencyFormatter.formatAmount(
                          userProvider.monthlyIncome),
                      onTap: () => context.push('/onboarding/income-setup'),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppTheme.textMuted),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _buildSectionCard([
                    _buildSettingRow(
                      label: 'Budget Setup',
                      subtitle: 'Adjust your spending limits',
                      onTap: () => context.push('/onboarding/budget-setup'),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppTheme.textMuted),
                    ),
                  ]),
                  const SizedBox(height: 24),
                  _buildSectionCard([
                    _buildSettingRow(
                      label: 'Import Data (CSV/JSON)',
                      onTap: () => context.push(AppRouter.comingSoon),
                      trailing: const Icon(Icons.add_circle_outline,
                          color: AppTheme.accentAmber),
                    ),
                    const Divider(color: AppTheme.borderColor),
                    _buildSettingRow(
                      label: 'Export Data',
                      onTap: () => context.push(AppRouter.comingSoon),
                      trailing: const Icon(Icons.download,
                          color: AppTheme.accentAmber),
                    ),
                    const Divider(color: AppTheme.borderColor),
                    _buildSettingRow(
                      label: 'Privacy Dashboard',
                      onTap: () =>
                          context.push('${AppRouter.settings}/privacy'),
                      trailing: const Icon(Icons.chevron_right,
                          color: AppTheme.textMuted),
                    ),
                    const Divider(color: AppTheme.borderColor),
                    _buildSettingRow(
                      label: 'Delete All Data',
                      labelColor: AppTheme.dangerRed,
                      onTap: _deleteAllData,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppTheme.dangerRed.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: AppTheme.dangerRed.withOpacity(0.3)),
                            ),
                            child: Text(
                              'Testing in Progress',
                              style: AppTextStyles.labelSmall.copyWith(
                                  color: AppTheme.dangerRed, fontSize: 10),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(Icons.delete_outline,
                              color: AppTheme.dangerRed),
                        ],
                      ),
                    ),
                  ]),
                  const SizedBox(height: 48),
                  Center(
                    child: Text(
                      '© 2026 Fynnix • Designed & Developed by Vishal',
                      style: AppTextStyles.labelSmall
                          .copyWith(color: AppTheme.textMuted),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(children: children),
    );
  }

  Widget _buildSettingRow({
    required String label,
    String? value,
    String? subtitle,
    Color? labelColor,
    required VoidCallback onTap,
    required Widget trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: AppTextStyles.bodyLarge.copyWith(
                          color: labelColor ?? AppTheme.textPrimary,
                          fontWeight: FontWeight.w500)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: AppTextStyles.labelSmall
                            .copyWith(color: AppTheme.textMuted, fontSize: 10)),
                  ],
                  if (value != null) ...[
                    const SizedBox(height: 4),
                    Text(value,
                        style: AppTextStyles.bodyMedium
                            .copyWith(color: AppTheme.textSecondary)),
                  ],
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
