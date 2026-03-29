import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../service_locator.dart';


class PrivacyDashboardScreen extends StatelessWidget {
  const PrivacyDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Permission status from Hive
    final smsPermission = ServiceLocator.hiveConfigStore.smsPermissionGranted;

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
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Your data, your control', style: AppTextStyles.headingLarge),
            const SizedBox(height: 24),
            
            // Status Blocks
            _buildStatusBlock(
              icon: Icons.check_circle_outline,
              iconColor: AppTheme.successGreen,
              title: 'Stored on device only',
              subtitle: 'Encrypted local database',
            ),
            const SizedBox(height: 12),
            _buildStatusBlock(
              icon: Icons.offline_pin_outlined,
              iconColor: AppTheme.successGreen,
              title: 'No server connection',
              subtitle: 'App works offline',
            ),
            const SizedBox(height: 12),
            _buildStatusBlock(
              icon: Icons.phone_android,
              iconColor: AppTheme.accentAmber,
              title: 'SMS read permission',
              subtitle: smsPermission ? 'Active (Automated tracking)' : 'Disabled (Manual entry only)',
            ),
            
            const SizedBox(height: 32),
            
            // Data Table Section
            Text('DATA BREAKDOWN', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.elevatedSurfaceColor,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(2),
                  1: FlexColumnWidth(1),
                  2: FlexColumnWidth(2),
                },
                children: [
                  _buildTableHeader(),
                  _buildTableRow('Transactions', 'Yes', 'On device'),
                  _buildTableRow('Budgets', 'Yes', 'On device'),
                  _buildTableRow('Categories', 'Yes', 'On device'),
                  _buildTableRow('Preferences', 'Yes', 'On device'),
                ],
              ),
            ),
            
            const SizedBox(height: 48),
            const SizedBox(height: 32),
            
            // Terms & Conditions Block
            Text('TERMS & CONDITIONS', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.elevatedSurfaceColor,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Text(
                'By using Finora, you agree that you are solely responsible for verifying the accuracy of analytics derived from your SMS data. Finora is a local-only tool and does not connect to bank servers, nor does it replace official financial advice. Your data remains entirely on your physical device.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary, height: 1.5),
              ),
            ),
            
            const SizedBox(height: 48),
            
            // Trademark Footer
            Center(
              child: Column(
                children: [
                  Text('© 2026 Finora', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textSecondary, letterSpacing: 1.1)),
                  const SizedBox(height: 4),
                  Text('Designed & Developed by Vishal', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBlock({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.elevatedSurfaceColor,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  TableRow _buildTableHeader() {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('DATA TYPE', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('STORED', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text('LOCATION', style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
        ),
      ],
    );
  }

  TableRow _buildTableRow(String label, String stored, String loc) {
    return TableRow(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(label, style: AppTextStyles.bodyMedium),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(stored, style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.successGreen)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(loc, style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary)),
        ),
      ],
    );
  }
}
