import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';

class PrivacyDashboardScreen extends StatefulWidget {
  const PrivacyDashboardScreen({super.key});

  @override
  State<PrivacyDashboardScreen> createState() => _PrivacyDashboardScreenState();
}

class _PrivacyDashboardScreenState extends State<PrivacyDashboardScreen> {
  int _transactionCount = 0;
  int _categoryOverrideCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final txns = await ServiceLocator.transactionRepository.getAll();
    final overrides = await ServiceLocator.categoryRepository.getAllOverrides();
    if (mounted) {
      setState(() {
        _transactionCount = txns.length;
        _categoryOverrideCount = overrides.length;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final smsGranted = ServiceLocator.hiveConfigStore.smsPermissionGranted;
    final hasPinOrBiometric = ServiceLocator.hiveConfigStore.hasPin ||
        ServiceLocator.hiveConfigStore.biometricEnabled;
    final consentGiven = ServiceLocator.hiveConfigStore.privacyConsentGiven;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text('Privacy Dashboard', style: AppTextStyles.headingSmall),
        centerTitle: true,
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accentAmber))
          : SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Your data, your control',
                      style: AppTextStyles.headingLarge),
                  const SizedBox(height: 6),
                  Text(
                    'Everything Fynnix stores, processes, and uses — '
                    'visible and auditable by you.',
                    style: AppTextStyles.bodyMedium
                        .copyWith(color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 28),
                  _sectionLabel('Data stored on this device'),
                  _statusBlock(
                    icon: Icons.lock_outline,
                    iconColor: AppTheme.successGreen,
                    title: 'OS-encrypted storage',
                    subtitle:
                        'Protected by Android/iOS device encryption. AES-256 upgrade ready.',
                    // title: 'AES-256 encrypted database',
                    // subtitle:
                    //     'All transactions encrypted with your device keystore',
                    status: true,
                  ),
                  _statusBlock(
                    icon: Icons.cloud_off_outlined,
                    iconColor: AppTheme.successGreen,
                    title: 'No server connection',
                    subtitle:
                        'App works fully offline — no data leaves this device',
                    status: true,
                  ),
                  _statusBlock(
                    icon: Icons.shield_outlined,
                    iconColor: hasPinOrBiometric
                        ? AppTheme.successGreen
                        : AppTheme.accentAmber,
                    title: 'App lock',
                    subtitle: hasPinOrBiometric
                        ? 'PIN or biometric protection is active'
                        : 'No PIN set — anyone can open the app',
                    status: hasPinOrBiometric,
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel('What is stored'),
                  _dataCountTile(
                    icon: Icons.receipt_long_outlined,
                    label: 'Transactions',
                    count: _transactionCount,
                  ),
                  _dataCountTile(
                    icon: Icons.category_outlined,
                    label: 'Your category corrections',
                    count: _categoryOverrideCount,
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel('Permissions'),
                  _statusBlock(
                    icon: Icons.sms_outlined,
                    iconColor: smsGranted
                        ? AppTheme.successGreen
                        : AppTheme.accentAmber,
                    title: 'SMS read access',
                    subtitle: smsGranted
                        ? 'Granted — used to auto-detect bank transactions'
                        : 'Not granted — transactions will not be auto-detected',
                    status: smsGranted,
                  ),
                  _statusBlock(
                    icon: Icons.verified_user_outlined,
                    iconColor: consentGiven
                        ? AppTheme.successGreen
                        : AppTheme.accentAmber,
                    title: 'Privacy consent',
                    subtitle: consentGiven
                        ? 'You consented during onboarding'
                        : 'Consent not recorded',
                    status: consentGiven,
                  ),
                  const SizedBox(height: 20),
                  _sectionLabel('What the AI uses'),
                  _transparencyCard(
                    'Insight generation',
                    'The insight engine reads your transaction list '
                        '(merchant names, amounts, dates, categories) '
                        'stored locally. It runs entirely on this device. '
                        'No data is sent to any server.',
                    Icons.auto_awesome_outlined,
                  ),
                  _transparencyCard(
                    'Categorisation learning',
                    'When you correct a category, Fynnix stores a '
                        'merchant→category mapping locally. This improves '
                        'future auto-categorisation without any cloud model.',
                    Icons.psychology_outlined,
                  ),
                  const SizedBox(height: 28),
                  _sectionLabel('Your controls'),
                  _controlRow(
                    label: 'Export all data',
                    icon: Icons.download_outlined,
                    onTap: () => context.push('/coming-soon'),
                  ),
                  _controlRow(
                    label: 'Delete all data',
                    icon: Icons.delete_outline,
                    iconColor: AppTheme.dangerRed,
                    onTap: () => _confirmWipe(context),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text,
            style: AppTextStyles.labelSmall
                .copyWith(color: AppTheme.textMuted, letterSpacing: .5)),
      );

  Widget _statusBlock({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool status,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyLarge),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: AppTextStyles.labelSmall
                        .copyWith(color: AppTheme.textSecondary)),
              ],
            ),
          ),
          Icon(
            status ? Icons.check_circle : Icons.warning_amber_outlined,
            color: status ? AppTheme.successGreen : AppTheme.accentAmber,
            size: 18,
          ),
        ],
      ),
    );
  }

  Widget _dataCountTile(
      {required IconData icon, required String label, required int count}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium)),
          Text(
            count.toString(),
            style:
                AppTextStyles.bodyLarge.copyWith(color: AppTheme.accentAmber),
          ),
        ],
      ),
    );
  }

  Widget _transparencyCard(String title, String body, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, color: AppTheme.accentAmber, size: 18),
            const SizedBox(width: 8),
            Text(title, style: AppTextStyles.bodyLarge),
          ]),
          const SizedBox(height: 8),
          Text(body,
              style: AppTextStyles.bodyMedium
                  .copyWith(color: AppTheme.textSecondary, height: 1.5)),
        ],
      ),
    );
  }

  Widget _controlRow({
    required String label,
    required IconData icon,
    Color? iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.cardRadius),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppTheme.elevatedSurfaceColor,
          borderRadius: BorderRadius.circular(AppTheme.cardRadius),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor ?? AppTheme.textSecondary, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: AppTextStyles.bodyMedium
                      .copyWith(color: iconColor ?? AppTheme.textPrimary)),
            ),
            const Icon(Icons.chevron_right,
                color: AppTheme.textMuted, size: 18),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmWipe(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.elevatedSurfaceColor,
        title: const Text('Delete all data?'),
        content: const Text(
          'This permanently deletes all transactions, categories, '
          'and settings from this device. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete everything',
                style: TextStyle(color: AppTheme.dangerRed)),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ServiceLocator.appResetService.wipeAllData();
      if (mounted) context.go('/onboarding/welcome');
    }
  }
}
