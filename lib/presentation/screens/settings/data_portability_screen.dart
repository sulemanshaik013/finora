import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_text_styles.dart';

class DataPortabilityScreen extends StatelessWidget {
  const DataPortabilityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppTheme.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text('Import & Export', style: AppTextStyles.headingSmall),
        centerTitle: true,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.accentAmber.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.import_export, color: AppTheme.accentAmber, size: 48),
              ),
              const SizedBox(height: 24),
              Text('Data Portability Coming Soon', style: AppTextStyles.headingLarge, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              Text(
                'We are working on enabling secure local backups. Soon you will be able to export your transactions as CSV or JSON and restore them on any device.',
                style: AppTextStyles.bodyMedium.copyWith(color: AppTheme.textSecondary, height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              _buildFeatureItem(Icons.table_view, 'CSV Export for Excel/Sheets'),
              const SizedBox(height: 12),
              _buildFeatureItem(Icons.settings_backup_restore, 'Full Local Backups'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppTheme.accentAmber),
        const SizedBox(width: 8),
        Text(label, style: AppTextStyles.labelSmall.copyWith(color: AppTheme.textMuted)),
      ],
    );
  }
}
